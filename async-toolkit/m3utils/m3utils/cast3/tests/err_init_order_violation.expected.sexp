(cast3-file
  (interface "ErrInitOrder"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ErrInitOrder" (exports "ErrInitOrder")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (assign (id y) (id x)) (assign (id x) 42) (send (id R) (id y)))))))))
