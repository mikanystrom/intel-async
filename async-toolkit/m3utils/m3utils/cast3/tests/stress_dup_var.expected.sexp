(cast3-file
  (interface "StressDupVar"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "StressDupVar" (exports "StressDupVar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id x) (integer #f #f 16 ()) none)) (send (id R) (id x))))))))
