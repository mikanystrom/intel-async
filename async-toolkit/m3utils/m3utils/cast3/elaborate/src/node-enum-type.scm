;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-enum-type.scm — Enumeration type nodes
;;
;; Node types defined here:
;;   enum-type — enumeration type with zero or more member names
;;
;; Layout:
;;   (enum-type VAL ...)
;;     VAL ... — string: enumeration member names (zero or more)
;;
;; Member ordinals are implicit: first string is ordinal 0, etc.
;;
;; Examples:
;;   (enum-type "idle" "running" "done" "error")  — 4 members
;;   (enum-type "a" "b" "c")                      — 3 members
;;   (enum-type)                                   — empty enum
;;
;; Invariants:
;;   - Every VAL is a string (the member name)
;;   - The node is variadic (no fixed field count beyond the tag)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (enum-type? x)
  (and (pair? x) (eq? (car x) 'enum-type)))

;; ===================================================================
;; Constructors
;; ===================================================================

;; (make-enum-type vals) — vals is a list of strings.
;; Builds the node. Does NOT validate.
(define (make-enum-type vals)
  (cons 'enum-type vals))

;; ===================================================================
;; Validators
;; ===================================================================

;; (enum-type-valid? x) — #t if x is a well-formed enum-type node.
;; Checks tag and that all values are strings.
(define (enum-type-valid? x)
  (and (pair? x)
       (eq? (car x) 'enum-type)
       (let loop ((rest (cdr x)))
         (cond ((null? rest) #t)
               ((not (string? (car rest))) #f)
               (else (loop (cdr rest)))))))

;; ===================================================================
;; Checked accessors
;; ===================================================================

;; (enum-type-vals node) — returns list of member name strings.
(define (enum-type-vals node)
  (if (not (enum-type? node))
      (error "enum-type-vals: not an enum-type" node)
      (cdr node)))
