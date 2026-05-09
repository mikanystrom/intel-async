(cast3-file
  (interface "ReduceXor"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ReduceXor" (exports "ReduceXor")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 3) (integer #f #f 8 ())) none)) (sequence (assign (array-access (id a) 0) 170) (assign (array-access (id a) 1) 85) (assign (array-access (id a) 2) 255) (assign (array-access (id a) 3) 0) (send (id R) (loop-expression i (range 0 (- 4 1)) ^ (array-access (id a) (id i)))))))))))
