(cast3-file
  (interface "EmptyChp"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "EmptyChp" (exports "EmptyChp")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        skip)))))
