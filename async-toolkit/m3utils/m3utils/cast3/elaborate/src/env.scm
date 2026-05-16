; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; env.scm — CAST-3 scope and environment model
;;
;; Environments are nested association structures following the
;; Modula-3 scoping discipline: interface scope, module scope,
;; CHP block scope.  Each environment has an optional parent;
;; lookup follows the chain.
;;
;; An environment binds names (symbols) to values.  Values are
;; typically one of:
;;   - A type (from types.scm)
;;   - A constant (number, boolean, string)
;;   - An interface record (for import bindings)
;;   - A function definition (s-expression)
;;   - A generic template (s-expression)
;;
;; Import bindings follow M3 qualified-import discipline:
;;   (import Foo)            — binds Foo to the interface record
;;   (from-import Foo T)     — binds T to Foo.T's value
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Environment representation
;; ===================================================================
;;
;; An environment is a vector:
;;   #(env <parent-or-#f> <bindings-alist> <imports-alist>)
;;
;; bindings:  ((name . value) ...)
;; imports:   ((local-name . interface-record) ...)
;;
;; We use alists (not hash tables) because scope sizes in CAST-3
;; are small (typically < 50 bindings per scope) and alists are
;; simpler to debug and serialize.

;; ===================================================================
;; Node accessors for structured S-expressions used in this file
;; ===================================================================
;;
;; See coding-practices.tex: use accessors, not bare car/cdr.

;; --- Interface sexp: (interface NAME BODY...) ---
;; (intf-sexp-name s) = (cadr s) for (interface NAME ...)
;; (intf-sexp-body s) = (cddr s) for (interface name BODY...)
(define (intf-sexp-name s) (cadr s))
(define (intf-sexp-body s) (cddr s))

;; --- Declaration sexp: (type-def NAME ...) / (const-def NAME ...) ---
;; (decl-name d) = (cadr d) for (type-def NAME ...)
(define (decl-name d) (cadr d))

;; --- Generic formal param: (param-interface NAME) / (param-nat NAME) ---
;; (formal-param-kind f) = (car f) for (KIND name)
;; (formal-param-name f) = (cadr f) for (kind NAME)
(define (formal-param-kind f) (car f))
(define (formal-param-name f) (cadr f))


(define *env-tag* 'env)

(define (make-env parent)
  (vector *env-tag* parent '() '()))

(define (env? x)
  (and (vector? x)
       (>= (vector-length x) 4)
       (eq? (vector-ref x 0) *env-tag*)))

(define (env-parent e)   (vector-ref e 1))
(define (env-bindings e) (vector-ref e 2))
(define (env-imports e)  (vector-ref e 3))

(define (env-set-bindings! e b) (vector-set! e 2 b))
(define (env-set-imports! e i)  (vector-set! e 3 i))


;; ===================================================================
;; Binding operations
;; ===================================================================

;; (env-bind! env name value) — add or replace a binding in the
;; innermost scope.  Does NOT propagate to parent.
(define (env-bind! env name value)
  (let* ((key (if (string? name) (string->symbol name) name))
         (existing (assoc key (env-bindings env))))
    (if existing
        ;; Replace in place
        (set-cdr! existing value)
        ;; Add new
        (env-set-bindings! env
                           (cons (cons key value)
                                 (env-bindings env))))))

;; (env-lookup env name) — look up a name, following the scope chain.
;; Returns the value, or #f if not found.
(define (env-lookup env name)
  (if (not env) #f
      (let* ((key (if (string? name) (string->symbol name) name))
             (found (assoc key (env-bindings env))))
        (if found
            (cdr found)
            (env-lookup (env-parent env) key)))))

;; (env-lookup-local env name) — look up only in the innermost scope.
(define (env-lookup-local env name)
  (let ((found (assoc (if (string? name) (string->symbol name) name)
                      (env-bindings env))))
    (if found (cdr found) #f)))

;; (env-bound? env name) — is name bound anywhere in the chain?
(define (env-bound? env name)
  (not (eq? #f (env-lookup env (if (string? name) (string->symbol name) name)))))

;; (env-names env) — list all names in the innermost scope.
(define (env-names env)
  (map car (env-bindings env)))

;; (env-all-names env) — list all names in the full chain, innermost first.
(define (env-all-names env)
  (if (not env) '()
      (append (env-names env) (env-all-names (env-parent env)))))


;; ===================================================================
;; Interface records
;; ===================================================================
;;
;; An interface record is what gets stored when you import an
;; interface.  It maps the interface's declared names to their
;; values (types, constants, functions, process types).
;;
;; Representation: (interface-record Name ((name . value) ...))
;; Name and binding keys are symbols.

(define (make-interface-record name bindings)
  (let ((sym-name (if (string? name) (string->symbol name) name))
        (sym-bindings (map (lambda (b)
                             (if (string? (car b))
                                 (cons (string->symbol (car b)) (cdr b))
                                 b))
                           bindings)))
    `(interface-record ,sym-name ,sym-bindings)))

(define (interface-record? x)
  (and (pair? x) (eq? (car x) 'interface-record)))

(define (interface-record-name ir)     (cadr ir))
(define (interface-record-bindings ir) (caddr ir))

;; Look up a name within an interface record.
(define (interface-record-lookup ir name)
  (let ((found (assoc (if (string? name) (string->symbol name) name)
                      (interface-record-bindings ir))))
    (if found (cdr found) #f)))


;; ===================================================================
;; Import operations
;; ===================================================================

;; (env-import! env intf-name [local-name])
;; Makes the interface available under the given local name (defaults
;; to intf-name).  The interface-record must already exist in the
;; environment chain or be passed explicitly.
;;
;; After import, qualified access Foo.T is resolved by looking
;; up Foo in the imports, then looking up T in the interface
;; record.

(define (env-import! env intf-record . opt-local-name)
  (let ((local-name (let ((n (if (null? opt-local-name)
                                 (interface-record-name intf-record)
                                 (car opt-local-name))))
                      (if (string? n) (string->symbol n) n))))
    (env-set-imports! env
                      (cons (cons local-name intf-record)
                            (env-imports env)))))

;; (env-lookup-qualified env intf-name member-name)
;; Resolve a qualified name like Foo.T.
(define (env-lookup-qualified env intf-name member-name)
  (let ((ir (env-lookup-import env intf-name)))
    (if ir
        (interface-record-lookup ir member-name)
        #f)))

;; (env-lookup-import env local-name)
;; Find the interface record for a given local import name.
(define (env-lookup-import env local-name)
  (if (not env) #f
      (let* ((key (if (string? local-name) (string->symbol local-name) local-name))
             (found (assoc key (env-imports env))))
        (if found
            (cdr found)
            (env-lookup-import (env-parent env) key)))))


;; (env-unit-has-import? env local-name)
;; Check that an interface is imported in the current compilation unit.
;; Walks the scope chain but stops before the root (global) env,
;; which imports ALL interfaces.  This enforces the rule that
;; qualified access requires an explicit import in the unit.
(define (env-unit-has-import? env local-name)
  (if (not env) #f
      (if (not (env-parent env)) #f   ;; root/global env — stop
          (let* ((key (if (string? local-name) (string->symbol local-name) local-name))
                 (found (assoc key (env-imports env))))
            (if found #t
                (env-unit-has-import? (env-parent env) key))))))

;; ===================================================================
;; FROM import (unqualified)
;; ===================================================================

;; (env-from-import! env intf-record orig-name [local-name])
;; Bind a single name from an interface into the local scope
;; unqualified.  This is "from Foo import T" or
;; "from Foo import T as MyT".
(define (env-from-import! env intf-record orig-name . opt-local-name)
  (let* ((orig-name (if (string? orig-name) (string->symbol orig-name) orig-name))
         (local-name (if (null? opt-local-name) orig-name
                         (let ((n (car opt-local-name)))
                           (if (string? n) (string->symbol n) n))))
         (value (interface-record-lookup intf-record orig-name)))
    (if value
        (env-bind! env local-name value)
        (begin
          (display (string-append
                    "ERROR: Semantic error: name '"
                    (symbol->string orig-name)
                    "' not found in interface '"
                    (symbol->string (interface-record-name intf-record)) "'."))
          (newline)))))



;; ===================================================================
;; Export (make interface names visible unqualified)
;; ===================================================================

;; (env-export! env intf-sexp)
;; Given an interface S-expression (from the parser), extract all
;; declared names and bind them into env.  This is used when a
;; module exports an interface — the interface's names become
;; available unqualified in the module body.
;;
;; intf-sexp is: (interface Name import ... decl ...)
;; Each decl is one of: (type-def ...), (type-opaque ...), (const-def ...),
;; (func-def ...), (func-external ...), etc.

(define (env-export! env intf-sexp)
  (let ((decls (filter (lambda (x)
                         (and (pair? x)
                              (memq (car x)
                                    '(type-def type-opaque
                                      const-def func-def func-external
                                      assume guarantee invariant
                                      ghost-var))))
                       (intf-sexp-body intf-sexp))))
    (for-each
     (lambda (decl)
       (let ((name (decl-name decl)))
         (env-bind! env name decl)))
     decls)))

;; Portable filter (in case not provided)
(define (filter pred lst)
  (cond
   ((null? lst) '())
   ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
   (else (filter pred (cdr lst)))))


;; ===================================================================
;; Generic substitution
;; ===================================================================

;; (env-substitute env formals actuals)
;; Create a new child environment where each formal parameter name
;; is bound to the corresponding actual.  This implements the M3
;; generic substitution rule:
;;
;;   GENERIC INTERFACE G(F1, F2, ...);
;;     Body
;;   END G.
;;
;;   INTERFACE I = G(A1, A2, ...) END I.
;;
;; is equivalent to:
;;
;;   INTERFACE I;
;;     IMPORT A1 AS F1, A2 AS F2, ...;
;;     Body
;;   END I.
;;
;; For interface parameters, the actual is an interface record and
;; is bound as an import (so F.T resolves to A.T).
;; For value parameters (nat, int, bool), the actual is a constant
;; and is bound directly.
;;
;; formals: list of (param-interface Name) | (param-nat Name) |
;;          (param-int Name) | (param-bool Name) |
;;          (param-function Name ...)
;; actuals: list of corresponding values/interface-records

(define (env-substitute env formals actuals)
  (if (not (= (length formals) (length actuals)))
      (error "env-substitute: formal/actual count mismatch"
             (length formals) (length actuals)))
  (let ((child (make-env env)))
    (for-each
     (lambda (formal actual)
       (let ((kind (formal-param-kind formal))
             (name (formal-param-name formal)))
         (case kind
           ((param-interface)
            ;; actual should be an interface-record; bind as import
            (if (interface-record? actual)
                (env-import! child actual name)
                (error "env-substitute: expected interface-record for"
                       name actual)))
           ((param-nat param-int param-bool)
            ;; actual is a constant value; bind directly
            (env-bind! child name actual))
           ((param-function)
            ;; actual is a function value or lambda
            (env-bind! child name actual))
           (else
            (error "env-substitute: unknown formal kind" kind name)))))
     formals actuals)
    child))


;; ===================================================================
;; Convenience: build interface record from interface sexp
;; ===================================================================

;; (interface-sexp->record intf-sexp)
;; Convert a parsed interface S-expression into an interface-record
;; suitable for import.  Extracts type-def, const-def, func-def, etc.

(define (interface-sexp->record intf-sexp)
  (let ((name (intf-sexp-name intf-sexp))
        (body (intf-sexp-body intf-sexp)))
    (let ((bindings
           (let loop ((items body) (acc '()))
             (if (null? items) (reverse acc)
                 (let ((item (car items)))
                   (if (and (pair? item)
                            (memq (car item)
                                  '(type-def type-opaque
                                    const-def func-def func-external
                                    assume guarantee invariant
                                    ghost-var)))
                       (loop (cdr items)
                             (cons (cons (decl-name item) item) acc))
                       (loop (cdr items) acc)))))))
      (make-interface-record name bindings))))
