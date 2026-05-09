(cast3-file
  (module "MBI" (exports "MBI")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) 0)))))
  (interface "MBI"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
