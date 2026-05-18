;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-block.scm — Block node (scoped declarations + body)
;;
;; Node type defined here:
;;   block — scoped block with declarations and a statement body
;;
;; Layout:
;;   (block (decls D1 D2 ...) (body S1 S2 ...))
;;     DECLS — sexp: tagged list (decls ...) of declaration nodes
;;     BODY  — sexp: tagged list (body ...) of statement nodes
;;
;; Invariants:
;;   - DECLS is a pair whose car is 'decls
;;   - BODY is a pair whose car is 'body
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicate
;; ===================================================================

(define (block? x)
  (and (pair? x) (eq? (car x) 'block)))

;; ===================================================================
;; Constructor
;; ===================================================================

(define (make-block decls body)
  (list 'block decls body))

;; ===================================================================
;; Validator
;; ===================================================================

;; (block-valid? x) — #t if x is a well-formed block node.
;; Checks tag, field count, and field types.
(define (block-valid? x)
  (and (pair? x)
       (eq? (car x) 'block)
       (= (length x) 3)
       (pair? (cadr x))            ;; DECLS must be a pair
       (eq? (sexp-tag (cadr x)) 'decls) ;; DECLS must be tagged 'decls
       (pair? (caddr x))          ;; BODY must be a pair
       (eq? (sexp-tag (caddr x)) 'body))) ;; BODY must be tagged 'body

;; ===================================================================
;; Checked accessors
;; ===================================================================

(define (block-decls node)
  (if (not (block? node))
      (error "block-decls: not a block" node)
      (cadr node)))

(define (block-body node)
  (if (not (block? node))
      (error "block-body: not a block" node)
      (caddr node)))
