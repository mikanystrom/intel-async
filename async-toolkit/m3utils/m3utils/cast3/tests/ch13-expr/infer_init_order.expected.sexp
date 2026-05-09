(cast3-file
  (interface "InferInitOrder"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "InferInitOrder" (exports "InferInitOrder")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) 10) (assign (id y) (+ (id x) 1)) (send (id R) (id y)))))))))
