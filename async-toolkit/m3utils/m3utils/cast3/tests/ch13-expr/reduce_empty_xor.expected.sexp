(cast3-file
  (interface "ReduceEmptyXor"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ReduceEmptyXor" (exports "ReduceEmptyXor")
    (reveal (id T) (process
      (chp
        (send (id R) (loop-expression i (range 0 (- 0 1)) ^ (id i))))))))
