; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; generics.scm — CAST-3 generic instantiation
;;
;; Implements the M3 substitution rule for generics:
;;
;;   INTERFACE I = G(A1, ..., An) END I.
;;
;; is equivalent to:
;;
;;   INTERFACE I;
;;     IMPORT A1 AS F1, ..., An AS Fn;
;;     Body
;;   END I.
;;
;; Value-parameter sugar: bare values (nat, int, bool) are wrapped
;; in anonymous interface records before substitution, so the
;; generic body sees them through the uniform qualified-name
;; mechanism.
;;
;; Memoization: instantiate-generic caches results keyed by
;; (generic-name, actual-parameters) to avoid redundant work.
;;
;; Depends on: types.scm, env.scm
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; 0. S-expression node accessors
;; ===================================================================
;;
;; Accessors for structured AST nodes processed in this file.
;; These replace bare car/cdr on known node types, per
;; coding-practices.tex.
;; Note: sexp-tag is defined in elab-resolve.scm (loaded before this).

;; Formal param node: (param-nat "name"), (param-int "name"), etc.
;; (get-formal-kind f) = (car f) for (KIND name)
(define (get-formal-kind f) (car f))
;; (get-formal-name f) = (cadr f) for (kind NAME)
(define (get-formal-name f) (cadr f))

;; Literal value nodes: (int-lit N), (bool-lit val)
;; (get-lit-value node) = (cadr node) for (int-lit VALUE)
(define (get-lit-value node) (cadr node))

;; Definition wrappers: (type-def "Name" body), (const-def "Name" val),
;;                       (type-opaque "Name" body)
;; (get-def-body-gen d) = (caddr d) for (type-def name BODY)
(define (get-def-body-gen d) (caddr d))

;; qualified reference: (qualified "Intf" "member")
;; (get-qualified-intf q) = (cadr q) for (qualified INTF member)
(define (get-qualified-intf q) (cadr q))
;; (get-qualified-member q) = (caddr q) for (qualified intf MEMBER)
(define (get-qualified-member q) (caddr q))

;; named-type: (named-type "name")
;; (get-named-type-name nt) = (cadr nt) for (named-type NAME)
(define (get-named-type-name nt) (cadr nt))

;; generic-interface / generic-module:
;;   (generic-interface "Name" (params ...) body...)
;; (get-generic-name g) = (cadr g) for (generic-interface NAME ...)
(define (get-generic-name g) (cadr g))
;; (get-generic-params-clause g) = (caddr g) for (... PARAMS ...)
(define (get-generic-params-clause g) (caddr g))
;; (get-generic-body g) = (cdddr g) for (... params BODY...)
(define (get-generic-body g) (cdddr g))

;; params clause: (params param1 param2 ...)
;; (get-params-formals pc) = (cdr pc) for (params F1 F2 ...)
(define (get-params-formals pc) (cdr pc))

;; interface-inst: (interface-inst "Name" "Generic" (actuals ...))
;; (get-iface-inst-name ii) = (cadr ii) for (interface-inst NAME ...)
(define (get-iface-inst-name ii) (cadr ii))
;; (get-iface-inst-generic ii) = (caddr ii) for (... GENERIC ...)
(define (get-iface-inst-generic ii) (caddr ii))
;; (get-iface-inst-actuals-clause ii) = (cadddr ii) for (... ACTUALS)
(define (get-iface-inst-actuals-clause ii) (cadddr ii))

;; actuals clause: (actuals a1 a2 ...)
;; (get-actuals-exprs ac) = (cdr ac) for (actuals A1 A2 ...)
(define (get-actuals-exprs ac) (cdr ac))

;; cast3-file: (cast3-file decl1 decl2 ...)
;; (get-cast3-file-decls sf) = (cdr sf) for (cast3-file D1 D2 ...)
(define (get-cast3-file-decls sf) (cdr sf))

;; Declaration name (shared by interface, module, generic-*, interface-inst):
;; (get-decl-name d) = (cadr d) for (tag NAME ...)
(define (get-decl-name d) (cadr d))

;; Declaration body (after tag + name): (interface "Name" body...)
;; (get-decl-body d) = (cddr d) for (tag name BODY...)
(define (get-decl-body d) (cddr d))

;; ===================================================================
;; Memoization table
;; ===================================================================

;; Key: (generic-name actual1 actual2 ...)
;; Value: the instantiated interface/module sexp
(define *generic-memo* '())

(define (memo-key generic-name actuals)
  (cons generic-name actuals))

(define (memo-lookup key)
  (let ((found (assoc key *generic-memo*)))
    (if found (cdr found) #f)))

(define (memo-store! key value)
  (set! *generic-memo* (cons (cons key value) *generic-memo*)))

(define (memo-clear!)
  (set! *generic-memo* '()))


;; ===================================================================
;; Value-parameter sugar
;; ===================================================================
;;
;; When a generic formal is (param-nat "W") and the actual is a
;; bare value like 32, we wrap it in an anonymous interface record
;; so that references to "W" in the body resolve through the
;; uniform env-substitute mechanism.
;;
;; For value params, env-substitute already binds them directly
;; (not as imports), so this wrapper is only needed if the generic
;; body uses the value-param name as a qualified prefix (which it
;; shouldn't for value params).  The real work is in env-substitute.
;;
;; However, for completeness and for the case where a value param
;; is passed where an interface param is expected (mixed generics),
;; we provide wrap-value-as-interface.

(define (wrap-value-as-interface param-name value param-kind)
  ;; Create an anonymous interface record with a single const binding.
  ;; The const name is the param name itself, so Foo.W resolves to
  ;; the interface's "W" const.
  (let ((type-tag (case param-kind
                    ((param-nat)  'const-def)
                    ((param-int)  'const-def)
                    ((param-bool) 'const-def)
                    (else (error "wrap-value-as-interface: bad kind" param-kind)))))
    (make-interface-record
     param-name
     (list (cons param-name `(,type-tag ,param-name ,value))))))


;; ===================================================================
;; Prepare actuals — normalize value params
;; ===================================================================
;;
;; Given formals and raw actuals (as they appear in the source sexp),
;; prepare the actual values for env-substitute.
;;
;; - Interface params: the actual must be an interface-record.
;;   If it's a string (interface name), look it up in env.
;; - Value params (nat, int, bool): the actual is used directly.
;; - Function params: the actual is a function sexp, used directly.

(define (prepare-actuals formals raw-actuals env)
  (if (not (= (length formals) (length raw-actuals)))
      (error "prepare-actuals: formal/actual count mismatch"
             (length formals) (length raw-actuals)))
  (map (lambda (formal actual)
         (let ((kind (get-formal-kind formal))
               (name (get-formal-name formal)))
           (case kind
             ((param-interface)
              (cond
               ;; Already an interface-record
               ((interface-record? actual) actual)
               ;; A string — look up the interface by name
               ((string? actual)
                (let ((ir (env-lookup env actual)))
                  (if (and ir (interface-record? ir))
                      ir
                      ;; Try looking it up as an import
                      (let ((ir2 (env-lookup-import env actual)))
                        (if ir2 ir2
                            (error "prepare-actuals: interface not found"
                                   actual))))))
               ;; A symbol — convert to string and look up
               ((symbol? actual)
                (let ((name-str actual))
                  (let ((ir (env-lookup env name-str)))
                    (if (and ir (interface-record? ir))
                        ir
                        (let ((ir2 (env-lookup-import env name-str)))
                          (if ir2 ir2
                              (error "prepare-actuals: interface not found"
                                     name-str)))))))
               (else
                (error "prepare-actuals: expected interface for param"
                       name actual))))
             ((param-nat param-int param-bool)
              ;; Accept raw values (numbers, booleans)
              ;; Also accept sexp (int-lit value) and extract
              ;; New format: bare numbers (no int-lit wrapper)
              (cond
               ((number? actual) actual)
               ((boolean? actual) actual)
               ((and (pair? actual) (memq (sexp-tag actual) '(int-lit hex-lit)))
                (get-lit-value actual))
               ((and (pair? actual) (eq? (sexp-tag actual) 'bool-lit))
                (get-lit-value actual))
               ;; Try evaluating as a constant expression in env
               ((string? actual)
                (let ((v (env-lookup env actual)))
                  (if v v
                      (error "prepare-actuals: cannot resolve value param"
                             name actual))))
               (else actual)))
             ((param-function)
              ;; Function params are passed through as-is
              actual)
             ((param-enum)
              ;; Enum params: the actual must be an enum type.
              ;; Accept: (enum-type ...) directly, or a name that
              ;; resolves to a type-def of an enum type in env.
              (cond
               ((enum-type? actual) actual)
               ((or (string? actual) (symbol? actual))
                (let* ((key (if (string? actual) (string->symbol actual) actual))
                       (v (env-lookup env key)))
                  (cond
                   ((enum-type? v) v)
                   ((and (type-def? v) (enum-type? (type-def-type v)))
                    (type-def-type v))
                   (else (error "prepare-actuals: expected enum type for param"
                                name actual)))))
               ((and (type-def? actual) (enum-type? (type-def-type actual)))
                (type-def-type actual))
               (else (error "prepare-actuals: expected enum type for param"
                            name actual))))
             (else
              (error "prepare-actuals: unknown formal kind"
                     kind name)))))
       formals raw-actuals))


;; ===================================================================
;; S-expression substitution
;; ===================================================================
;;
;; Walk an S-expression tree and replace:
;; 1. (qualified "FormalName" "member") -> look up in substitution env
;; 2. (named-type "FormalName") -> if it's a value param, the value
;; 3. (ident "FormalName") -> if it's a value param, the value
;;
;; For interface params, qualified references are the normal access
;; pattern.  For value params, bare name references are the pattern.

;; Unwrap type-def / type-opaque / const-def wrappers to get the value
(define (unwrap-decl v)
  (cond
   ((type-def? v) (type-def-type v))
   ((and (pair? v) (eq? (sexp-tag v) 'type-opaque)) (caddr v))
   ((const-def? v) (const-def-expr v))
   (else v)))

(define (sexp-substitute sexp subst-env formals)
  (cond
   ((not (pair? sexp)) sexp)

   ;; qualified reference: (qualified "Intf" "name")
   ((eq? (sexp-tag sexp) 'qualified)
    (let* ((intf-name (get-qualified-intf sexp))
           (member-name (get-qualified-member sexp))
           (resolved (env-lookup-qualified subst-env intf-name member-name)))
      (if resolved (unwrap-decl resolved) sexp)))

   ;; qualified type reference
   ((qualified-type? sexp)
    (let* ((intf-name (qualified-type-intf sexp))
           (member-name (qualified-type-name sexp))
           (resolved (env-lookup-qualified subst-env intf-name member-name)))
      (if resolved (unwrap-decl resolved) sexp)))

   ;; named-type: might be a value param name
   ((named-type? sexp)
    (let* ((name (named-type-name sexp))
           (resolved (env-lookup-local-formal name formals subst-env)))
      (if resolved resolved sexp)))

   ;; ident / id: might be a value param name
   ((id? sexp)
    (let* ((name (id-name sexp))
           (resolved (env-lookup-local-formal name formals subst-env)))
      (if resolved resolved sexp)))

   ;; Otherwise, recurse
   (else
    (map (lambda (child) (sexp-substitute child subst-env formals))
         sexp))))

;; Helper: check if name is a value-param formal, and if so return
;; its bound value from the substitution environment
(define (env-lookup-local-formal name formals subst-env)
  (let ((formal (find-formal name formals)))
    (if (and formal
             (memq (get-formal-kind formal) '(param-nat param-int param-bool
                                              param-function param-enum)))
        (env-lookup subst-env name)
        #f)))

(define (find-formal name formals)
  (cond
   ((null? formals) #f)
   ((equal? (get-formal-name (car formals)) name) (car formals))
   (else (find-formal name (cdr formals)))))


;; ===================================================================
;; Main entry point
;; ===================================================================

;; (instantiate-generic generic-sexp actuals env)
;;
;; generic-sexp:  (generic-interface "Name" (params param ...) ...)
;;            or: (generic-module "Name" (params param ...) ...)
;; actuals:       list of raw actual values/names
;; env:           the environment in which to resolve interface names
;;
;; Returns the instantiated sexp (an interface or module sexp with
;; all formal references replaced by actuals).

(define (instantiate-generic generic-sexp actuals env)
  (let* ((gen-kind (sexp-tag generic-sexp))
         (gen-name (get-generic-name generic-sexp))
         (params-clause (get-generic-params-clause generic-sexp))
         (formals (get-params-formals params-clause))
         (body (get-generic-body generic-sexp))
         ;; Prepare actuals first, then use evaluated values for memo key
         (prepared (prepare-actuals formals actuals env))
         (key (memo-key gen-name prepared)))

    ;; Check memo (keyed on evaluated actuals, not raw)
    (or (memo-lookup key)

        (let* (

               ;; Create substitution environment
               (subst-env (env-substitute env formals prepared))

               ;; Substitute through the body
               (new-body (map (lambda (item)
                                (sexp-substitute item subst-env formals))
                              body))

               ;; Build the result — convert generic-interface to interface, etc.
               (result-kind (case gen-kind
                              ((generic-interface) 'interface)
                              ((generic-module) 'module)
                              (else gen-kind)))

               ;; Strip out the params clause; the result is concrete
               (result `(,result-kind ,gen-name ,@new-body)))

          ;; Store in memo
          (memo-store! key result)

          result))))


;; ===================================================================
;; Instantiate from interface-inst sexp
;; ===================================================================
;;
;; (interface-inst "Name" "GenericName" (actuals actual ...))
;;
;; Looks up the generic by name in env, then instantiates it.
;; The result is re-tagged with the new name.

(define (instantiate-interface-inst inst-sexp env)
  (let* ((inst-name (get-iface-inst-name inst-sexp))
         (gen-name (get-iface-inst-generic inst-sexp))
         (actuals-clause (get-iface-inst-actuals-clause inst-sexp))
         (raw-actuals (get-actuals-exprs actuals-clause))
         (generic (env-lookup env gen-name)))
    (if (not generic)
        (error "instantiate-interface-inst: generic not found" gen-name))
    (if (not (or (generic-interface? generic) (generic-module? generic)))
        (error "instantiate-interface-inst: not a generic" gen-name generic))
    (let ((result (instantiate-generic generic raw-actuals env)))
      ;; Re-tag with the instance name
      `(,(sexp-tag result) ,inst-name ,@(get-decl-body result)))))


;; ===================================================================
;; Batch instantiation
;; ===================================================================
;;
;; Process all (interface-inst ...) forms in a file sexp, returning
;; a new file sexp with generics replaced by concrete interfaces.

(define (instantiate-all-generics file-sexp env)
  (if (not (and (pair? file-sexp) (eq? (sexp-tag file-sexp) 'cast3-file)))
      (error "instantiate-all-generics: expected cast3-file" file-sexp))

  ;; First pass: register all generics in env
  (for-each
   (lambda (decl)
     (when (or (generic-interface? decl) (generic-module? decl))
       (env-bind! env (get-decl-name decl) decl)))
   (get-cast3-file-decls file-sexp))

  ;; Second pass: instantiate all interface-inst forms
  (let ((new-decls
         (map (lambda (decl)
                (if (and (pair? decl) (eq? (sexp-tag decl) 'interface-inst))
                    (let ((result (instantiate-interface-inst decl env)))
                      ;; Register the result in env for later references
                      (let ((ir (interface-sexp->record result)))
                        (env-bind! env (get-decl-name result) ir)
                        (env-import! env ir))
                      result)
                    decl))
              (get-cast3-file-decls file-sexp))))
    `(cast3-file ,@new-decls)))

;; Portable `when` — uses mscheme's non-hygienic macro form
(define when
  (macro (test . body)
    `(if ,test (begin ,@body))))
