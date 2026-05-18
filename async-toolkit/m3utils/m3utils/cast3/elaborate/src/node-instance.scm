;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-instance.scm — Process instance nodes
;;
;; Node type defined here:
;;   instance — process instantiation within a subcells block
;;
;; Layout (canonical, from elab-resolve):
;;   (instance NAME PROC-TYPE (actuals A1 ...) (bindings B1 ...)
;;     [(strap-bindings S1 ...)] [(source-intf INTF)])
;;
;; Layout (simplified, from elab-typecheck reconstruction):
;;   (instance NAME PROC-TYPE (bindings B1 ...))
;;
;; Fixed fields:
;;   NAME      — string or symbol: the instance identifier
;;   PROC-TYPE — sexp: the process type being instantiated
;;
;; Tagged clauses (variable-length tail, searched by tag):
;;   (actuals ...)         — actual parameter expressions (may be absent)
;;   (bindings ...)        — port-to-channel binding expressions
;;   (strap-bindings ...)  — strap parameter bindings (optional)
;;   (source-intf NAME)    — originating interface name (optional)
;;
;; Invariants:
;;   - NAME is a string or symbol
;;   - PROC-TYPE is a pair (a type sexp)
;;   - At minimum, a (bindings ...) clause is present in the tail
;;   - Tagged clauses in the tail are pairs whose car is the tag
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (instance? x)
  (and (pair? x) (eq? (car x) 'instance)))

;; ===================================================================
;; Constructor
;; ===================================================================

;; (make-instance name proc-type actuals-exprs bindings-exprs)
;; Creates the canonical form with actuals and bindings clauses.
(define (make-instance name proc-type actuals-exprs bindings-exprs)
  (list 'instance name proc-type
        (cons 'actuals actuals-exprs)
        (cons 'bindings bindings-exprs)))

;; ===================================================================
;; Validator
;; ===================================================================

;; (instance-valid? x) — #t if x is a well-formed instance node.
;; Checks tag, minimum field count, field types, and that a
;; bindings clause exists somewhere in the tail.
(define (instance-valid? x)
  (and (pair? x)
       (eq? (car x) 'instance)
       (>= (length x) 4)              ;; tag + name + type + at least one clause
       (or (string? (cadr x))         ;; NAME is string
           (symbol? (cadr x)))        ;; or symbol
       (pair? (caddr x))              ;; PROC-TYPE must be a type sexp
       ;; At least one tagged clause in the tail
       (pair? (cdddr x))
       ;; Every tail element must be a tagged clause (pair with symbol car)
       (let loop ((clauses (cdddr x)))
         (cond ((null? clauses) #t)
               ((not (pair? (car clauses))) #f)
               ((not (symbol? (car (car clauses)))) #f)
               (else (loop (cdr clauses)))))))

;; ===================================================================
;; Internal: search for a tagged clause in the tail
;; ===================================================================

(define (instance--find-clause tag node)
  (let loop ((items (cdddr node)))
    (cond ((null? items) #f)
          ((and (pair? (car items)) (eq? (sexp-tag (car items)) tag))
           (car items))
          (else (loop (cdr items))))))

;; ===================================================================
;; Checked accessors — fixed fields
;; ===================================================================

(define (instance-name node)
  (if (not (instance? node))
      (error "instance-name: not an instance" node)
      (cadr node)))

(define (instance-proc-type node)
  (if (not (instance? node))
      (error "instance-proc-type: not an instance" node)
      (caddr node)))

;; ===================================================================
;; Checked accessors — tagged clauses
;; ===================================================================

;; (instance-actuals-clause node) — returns the (actuals ...) clause, or #f.
(define (instance-actuals-clause node)
  (if (not (instance? node))
      (error "instance-actuals-clause: not an instance" node)
      (instance--find-clause 'actuals node)))

;; (instance-actuals node) — returns the list of actual expressions.
;; Returns () if no actuals clause is present.
(define (instance-actuals node)
  (if (not (instance? node))
      (error "instance-actuals: not an instance" node)
      (let ((clause (instance--find-clause 'actuals node)))
        (if clause (cdr clause) '()))))

;; (instance-bindings-clause node) — returns the (bindings ...) clause, or #f.
(define (instance-bindings-clause node)
  (if (not (instance? node))
      (error "instance-bindings-clause: not an instance" node)
      (instance--find-clause 'bindings node)))

;; (instance-bindings node) — returns the list of binding expressions.
;; Returns () if no bindings clause is present.
(define (instance-bindings node)
  (if (not (instance? node))
      (error "instance-bindings: not an instance" node)
      (let ((clause (instance--find-clause 'bindings node)))
        (if clause (cdr clause) '()))))

;; (instance-has-strap-bindings? node) — #t if strap-bindings clause exists.
(define (instance-has-strap-bindings? node)
  (if (not (instance? node))
      (error "instance-has-strap-bindings?: not an instance" node)
      (if (instance--find-clause 'strap-bindings node) #t #f)))

;; (instance-strap-bindings node) — returns the (strap-bindings ...) clause, or #f.
(define (instance-strap-bindings node)
  (if (not (instance? node))
      (error "instance-strap-bindings: not an instance" node)
      (instance--find-clause 'strap-bindings node)))

;; (instance-has-source-intf? node) — #t if source-intf clause exists.
(define (instance-has-source-intf? node)
  (if (not (instance? node))
      (error "instance-has-source-intf?: not an instance" node)
      (if (instance--find-clause 'source-intf node) #t #f)))

;; (instance-source-intf node) — returns the interface name, or #f.
(define (instance-source-intf node)
  (if (not (instance? node))
      (error "instance-source-intf: not an instance" node)
      (let ((clause (instance--find-clause 'source-intf node)))
        (if clause (cadr clause) #f))))
