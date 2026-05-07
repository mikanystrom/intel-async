(cast3-file
  (interface "ErrUndeclaredVar"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ErrUndeclaredVar" (exports "ErrUndeclaredVar")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) (+ (id y) 1)) (send (id R) (id x)))))))))
