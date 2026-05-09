(cast3-file
  (interface "ReduceIdentity"
    (type-opaque T (process-type
        (port R + (integer #f #f () ())))))
  (module "ReduceIdentity" (exports "ReduceIdentity")
    (reveal (id T) (process
      (chp
        (sequence (send (id R) (loop-expression i (range 0 (- 0 1)) + (id i))) (send (id R) (loop-expression i (range 0 (- 0 1)) * (id i))) (send (id R) (loop-expression i (range 0 (- 0 1)) & (id i))) (send (id R) (loop-expression i (range 0 (- 0 1)) | (id i))) (send (id R) (loop-expression i (range 0 (- 0 1)) ^ (id i)))))))))
