;; hamming-weight.scm — Hamming weight (popcount) in Scheme.
;;
;; Called from CHP-3 via the FFI binding:
;;   external procedure hamming_weight(-n : bits[32]) : nat
;;     = scheme "hamming-weight";
;;
;; The mscheme runtime converts between CHP-3 types and Scheme
;; integers at the call boundary.

(define (hamming-weight n)
  ;; Kernighan's trick adapted for Scheme.
  ;; Works on non-negative integers of any size.
  (let loop ((v n) (count 0))
    (if (= v 0)
        count
        ;; v & (v - 1) clears the lowest set bit.
        ;; Scheme has arbitrary precision, so bitwise-and works
        ;; for any width.
        (loop (bitwise-and v (- v 1)) (+ count 1)))))
