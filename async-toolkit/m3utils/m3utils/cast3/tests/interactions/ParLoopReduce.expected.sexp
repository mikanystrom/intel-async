(cast3-file
  (interface "ParLoopReduce"
    (type-opaque T (process-type
        (port R + (integer #f #f () ()))
        (port S + (integer #f #f () ())))))
  (module "ParLoopReduce" (exports "ParLoopReduce")
    (reveal (id T) (process
      (chp
        (parallel (send (id R) (loop-expression i (range 0 (- 10 1)) + (id i))) (send (id S) (loop-expression i (range 1 5) * (id i)))))))))
