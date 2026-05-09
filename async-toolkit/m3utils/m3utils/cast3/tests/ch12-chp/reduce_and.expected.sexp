(cast3-file
  (interface "ReduceAnd"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ReduceAnd" (exports "ReduceAnd")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 3) (integer #f #f 8 ())) none)) (sequence (assign (array-access (id a) 0) 255) (assign (array-access (id a) 1) 15) (assign (array-access (id a) 2) 240) (assign (array-access (id a) 3) 85) (send (id R) (loop-expression i (range 0 (- 4 1)) & (array-access (id a) (id i)))))))))))
