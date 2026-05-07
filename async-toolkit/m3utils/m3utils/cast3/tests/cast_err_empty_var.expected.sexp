(cast3-file
  (interface "EmptyVar"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "EmptyVar" (exports "EmptyVar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 2 (5 3)) none)) (send (id R) 0)))))))
