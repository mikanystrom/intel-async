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
         (let ((kind (car formal))
               (name (cadr formal)))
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
                (let ((name-str (symbol->string actual)))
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
              (cond
               ((number? actual) actual)
               ((boolean? actual) actual)
               ((and (pair? actual) (eq? (car actual) 'int-lit))
                (cadr actual))
               ((and (pair? actual) (eq? (car actual) 'bool-lit))
                (cadr actual))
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
  (if (and (pair? v) (memq (car v) '(type-def type-opaque type-branded)))
      (caddr v)    ;; extract the type body from (type-def "Name" type-body)
      (if (and (pair? v) (eq? (car v) 'const-def))
          (caddr v)  ;; extract the value from (const-def "Name" value)
          v)))

(define (sexp-substitute sexp subst-env formals)
  (cond
   ((not (pair? sexp)) sexp)

   ;; qualified reference: (qualified "Intf" "name")
   ((eq? (car sexp) 'qualified)
    (let* ((intf-name (cadr sexp))
           (member-name (caddr sexp))
           (resolved (env-lookup-qualified subst-env intf-name member-name)))
      (if resolved (unwrap-decl resolved) sexp)))

   ;; qualified type reference
   ((eq? (car sexp) 'qualified-type)
    (let* ((intf-name (cadr sexp))
           (member-name (caddr sexp))
           (resolved (env-lookup-qualified subst-env intf-name member-name)))
      (if resolved (unwrap-decl resolved) sexp)))

   ;; named-type: might be a value param name
   ((eq? (car sexp) 'named-type)
    (let* ((name (cadr sexp))
           (resolved (env-lookup-local-formal name formals subst-env)))
      (if resolved resolved sexp)))

   ;; ident: might be a value param name
   ((eq? (car sexp) 'ident)
    (let* ((name (cadr sexp))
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
             (memq (car formal) '(param-nat param-int param-bool
                                  param-function)))
        (env-lookup subst-env name)
        #f)))

(define (find-formal name formals)
  (cond
   ((null? formals) #f)
   ((equal? (cadr (car formals)) name) (car formals))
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
  (let* ((gen-kind (car generic-sexp))
         (gen-name (cadr generic-sexp))
         (params-clause (caddr generic-sexp))
         (formals (cdr params-clause))   ;; skip the 'params tag
         (body (cdddr generic-sexp))     ;; everything after params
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
  (let* ((inst-name (cadr inst-sexp))
         (gen-name (caddr inst-sexp))
         (actuals-clause (cadddr inst-sexp))
         (raw-actuals (cdr actuals-clause))  ;; skip 'actuals tag
         (generic (env-lookup env gen-name)))
    (if (not generic)
        (error "instantiate-interface-inst: generic not found" gen-name))
    (if (not (and (pair? generic)
                  (memq (car generic) '(generic-interface generic-module))))
        (error "instantiate-interface-inst: not a generic" gen-name generic))
    (let ((result (instantiate-generic generic raw-actuals env)))
      ;; Re-tag with the instance name
      `(,(car result) ,inst-name ,@(cddr result)))))


;; ===================================================================
;; Batch instantiation
;; ===================================================================
;;
;; Process all (interface-inst ...) forms in a file sexp, returning
;; a new file sexp with generics replaced by concrete interfaces.

(define (instantiate-all-generics file-sexp env)
  (if (not (and (pair? file-sexp) (eq? (car file-sexp) 'cast3-file)))
      (error "instantiate-all-generics: expected cast3-file" file-sexp))

  ;; First pass: register all generics in env
  (for-each
   (lambda (decl)
     (when (and (pair? decl)
                (memq (car decl) '(generic-interface generic-module)))
       (env-bind! env (cadr decl) decl)))
   (cdr file-sexp))

  ;; Second pass: instantiate all interface-inst forms
  (let ((new-decls
         (map (lambda (decl)
                (if (and (pair? decl) (eq? (car decl) 'interface-inst))
                    (let ((result (instantiate-interface-inst decl env)))
                      ;; Register the result in env for later references
                      (let ((ir (interface-sexp->record result)))
                        (env-bind! env (cadr result) ir)
                        (env-import! env ir))
                      result)
                    decl))
              (cdr file-sexp))))
    `(cast3-file ,@new-decls)))

;; Portable `when` — uses mscheme's non-hygienic macro form
(define when
  (macro (test . body)
    `(if ,test (begin ,@body))))
