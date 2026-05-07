(cast3-file
  (interface "ErrDupVar"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ErrDupVar" (exports "ErrDupVar")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id x) (boolean #f) none)) (send (id R) 0)))))))
