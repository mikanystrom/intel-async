(cast3-file
  (interface "ReduceEmptyAdd"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ReduceEmptyAdd" (exports "ReduceEmptyAdd")
    (reveal (id T) (process
      (chp
        (send (id R) (loop-expression i (range 0 (- 0 1)) + (id i))))))))
