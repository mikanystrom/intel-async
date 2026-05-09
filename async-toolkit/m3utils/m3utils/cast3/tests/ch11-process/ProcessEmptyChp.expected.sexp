(cast3-file
  (interface "ProcessEmptyChp"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessEmptyChp" (exports "ProcessEmptyChp")
    (reveal (id T) (process
      (chp
        skip)))))
