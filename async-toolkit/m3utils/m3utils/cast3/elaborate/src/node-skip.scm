;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-skip.scm — Skip (no-op) statement
;;
;; Representation:
;;   The bare symbol 'skip (NOT a list).
;;   This matches cspc convention (blocking.scm).
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define (skip? x) (eq? x 'skip))
(define (make-skip) 'skip)
