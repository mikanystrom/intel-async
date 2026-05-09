(cast3-file
  (interface "PrecMulUnary"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PrecMulUnary" (exports "PrecMulUnary")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (send (id R) (+ (* 2 (- 3)) 10)))))))))
