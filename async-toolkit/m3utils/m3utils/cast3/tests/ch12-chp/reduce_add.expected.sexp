(cast3-file
  (interface "ReduceAdd"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "ReduceAdd" (exports "ReduceAdd")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 3) (integer #f #f 16 ())) none)) (sequence (assign (array-access (id a) 0) 1) (assign (array-access (id a) 1) 2) (assign (array-access (id a) 2) 3) (assign (array-access (id a) 3) 4) (send (id R) (loop-expression i (range 0 (- 4 1)) + (array-access (id a) (id i)))))))))))
