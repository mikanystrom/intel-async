;; hamming-weight.scm — Hamming weight (popcount) in Scheme.
;;
;; Called from CHP-3 via the FFI binding:
;;   external procedure hamming_weight(-n : bits[32]) : nat
;;     = scheme "hamming-weight";
;;
;; The mscheme runtime converts between CHP-3 types and Scheme
;; integers at the call boundary.
;;
;; Note: mscheme provides `bitwise-and` as a builtin.
;; Verified: (bitwise-and 15 6) => 6.
;; Alternative without bitwise-and:
;;   (define (clear-lowest-bit v)
;;     (- v (let loop ((b 1))
;;             (if (= (remainder v b) 0) (loop (* b 2)) (remainder v b)))))

(define (hamming-weight n)
  ;; Kernighan's trick: v & (v - 1) clears the lowest set bit.
  ;; Scheme has arbitrary precision, so this works for any width.
  (let loop ((v n) (count 0))
    (if (= v 0)
        count
        (loop (bitwise-and v (- v 1)) (+ count 1)))))
