(cast3-file
  (interface "ErrReadOutput"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ErrReadOutput" (exports "ErrReadOutput")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (recv (id R) (id x))))))))
