;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-process-type.scm — Process type nodes (port signatures)
;;
;; Node types defined here:
;;   process-type — a type describing a process's port interface
;;   port         — a single port within a process-type
;;   strap-port   — a compile-time parameter port (bound at instantiation)
;;   port-array   — an array of ports (schema-level)
;;
;; Layout:
;;   (process-type PORT ...)
;;     PORT ... — zero or more port/strap-port/port-array children
;;
;;   (port NAME DIR TYPE-EXPR)
;;     NAME      — string: port identifier
;;     DIR       — symbol: - (input), + (output), +- (inout)
;;     TYPE-EXPR — sexp: the port's type expression
;;
;;   (strap-port NAME DIR TYPE-EXPR)
;;     NAME      — string: port identifier
;;     DIR       — symbol: - (input), + (output), +- (inout)
;;     TYPE-EXPR — sexp: the port's type expression
;;
;;   (port-array NAME RANGE DIR TYPE-EXPR)
;;     NAME      — string: port identifier
;;     RANGE     — sexp: (range lo hi) specifying array bounds
;;     DIR       — symbol: - (input), + (output), +- (inout)
;;     TYPE-EXPR — sexp: the port's type expression
;;
;; Invariants:
;;   - process-type children are each port, strap-port, or port-array
;;   - NAME is a string (after elaboration; symbols before)
;;   - DIR is one of the symbols: - + +-
;;   - TYPE-EXPR is a type sexp (pair)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (process-type? x)
  (and (pair? x) (eq? (car x) 'process-type)))

(define (port? x)
  (and (pair? x) (eq? (car x) 'port)))

(define (strap-port? x)
  (and (pair? x) (eq? (car x) 'strap-port)))

(define (port-array? x)
  (and (pair? x) (eq? (car x) 'port-array)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-process-type ports)
  (cons 'process-type ports))

(define (make-port name dir type-expr)
  (list 'port name dir type-expr))

(define (make-strap-port name dir type-expr)
  (list 'strap-port name dir type-expr))

(define (make-port-array name range dir type-expr)
  (list 'port-array name range dir type-expr))

;; ===================================================================
;; Validators
;; ===================================================================

;; Valid direction symbol?
(define (valid-port-dir? d)
  (memq d '(- + +-)))

;; (port-valid? x) — #t if x is a well-formed port node.
(define (port-valid? x)
  (and (pair? x)
       (eq? (car x) 'port)
       (= (length x) 4)
       (or (string? (cadr x)) (symbol? (cadr x)))  ;; NAME: string or symbol
       (valid-port-dir? (caddr x))                  ;; DIR
       (pair? (cadddr x))))                         ;; TYPE-EXPR

;; (strap-port-valid? x) — #t if x is a well-formed strap-port node.
(define (strap-port-valid? x)
  (and (pair? x)
       (eq? (car x) 'strap-port)
       (= (length x) 4)
       (or (string? (cadr x)) (symbol? (cadr x)))  ;; NAME
       (valid-port-dir? (caddr x))                  ;; DIR
       (pair? (cadddr x))))                         ;; TYPE-EXPR

;; (port-array-valid? x) — #t if x is a well-formed port-array node.
(define (port-array-valid? x)
  (and (pair? x)
       (eq? (car x) 'port-array)
       (= (length x) 5)
       (or (string? (cadr x)) (symbol? (cadr x)))  ;; NAME
       (pair? (caddr x))                            ;; RANGE
       (valid-port-dir? (cadddr x))                 ;; DIR
       (pair? (car (cddddr x)))))                   ;; TYPE-EXPR

;; (process-type-valid? x) — #t if x is a well-formed process-type node.
;; Checks tag and that all children are valid port variants.
(define (process-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'process-type)
       (let loop ((children (cdr x)))
         (cond
           ((null? children) #t)
           ((port-valid? (car children)) (loop (cdr children)))
           ((strap-port-valid? (car children)) (loop (cdr children)))
           ((port-array-valid? (car children)) (loop (cdr children)))
           (else #f)))))

;; ===================================================================
;; Checked accessors — process-type
;; ===================================================================

;; All children (ports, strap-ports, port-arrays)
(define (process-type-children node)
  (if (not (process-type? node))
      (error "process-type-children: not a process-type" node)
      (cdr node)))

;; Only regular port entries
(define (process-type-ports node)
  (if (not (process-type? node))
      (error "process-type-ports: not a process-type" node)
      (filter (lambda (x) (and (pair? x) (eq? (car x) 'port))) (cdr node))))

;; Only strap-port entries
(define (process-type-strap-ports node)
  (if (not (process-type? node))
      (error "process-type-strap-ports: not a process-type" node)
      (filter (lambda (x) (and (pair? x) (eq? (car x) 'strap-port))) (cdr node))))

;; Only port-array entries
(define (process-type-port-arrays node)
  (if (not (process-type? node))
      (error "process-type-port-arrays: not a process-type" node)
      (filter (lambda (x) (and (pair? x) (eq? (car x) 'port-array))) (cdr node))))

;; ===================================================================
;; Checked accessors — port / strap-port
;; ===================================================================

(define (port-name node)
  (if (not (or (port? node) (strap-port? node)))
      (error "port-name: not a port or strap-port" node)
      (cadr node)))

(define (port-dir node)
  (if (not (or (port? node) (strap-port? node)))
      (error "port-dir: not a port or strap-port" node)
      (caddr node)))

(define (port-type node)
  (if (not (or (port? node) (strap-port? node)))
      (error "port-type: not a port or strap-port" node)
      (cadddr node)))

;; ===================================================================
;; Checked accessors — port-array
;; ===================================================================

(define (port-array-name node)
  (if (not (port-array? node))
      (error "port-array-name: not a port-array" node)
      (cadr node)))

(define (port-array-range node)
  (if (not (port-array? node))
      (error "port-array-range: not a port-array" node)
      (caddr node)))

(define (port-array-dir node)
  (if (not (port-array? node))
      (error "port-array-dir: not a port-array" node)
      (cadddr node)))

(define (port-array-type node)
  (if (not (port-array? node))
      (error "port-array-type: not a port-array" node)
      (car (cddddr node))))
