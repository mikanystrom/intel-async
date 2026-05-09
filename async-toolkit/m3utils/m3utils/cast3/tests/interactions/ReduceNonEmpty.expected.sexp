(cast3-file
  (interface "ReduceNonEmpty"
    (type-opaque T (process-type
        (port R + (integer #f #f () ())))))
  (module "ReduceNonEmpty" (exports "ReduceNonEmpty")
    (reveal (id T) (process
      (chp
        (sequence (send (id R) (loop-expression i (range 0 (- 5 1)) + (id i))) (send (id R) (loop-expression i (range 1 4) * (id i))) (send (id R) (loop-expression i (range 0 (- 4 1)) & (id i))) (send (id R) (loop-expression i (range 0 (- 4 1)) | (id i))) (send (id R) (loop-expression i (range 0 (- 4 1)) ^ (id i)))))))))
