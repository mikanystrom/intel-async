(cast3-file
  (interface "ReduceEmptyAnd"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ReduceEmptyAnd" (exports "ReduceEmptyAnd")
    (reveal (id T) (process
      (chp
        (send (id R) (loop-expression i (range 0 (- 0 1)) & (id i))))))))
