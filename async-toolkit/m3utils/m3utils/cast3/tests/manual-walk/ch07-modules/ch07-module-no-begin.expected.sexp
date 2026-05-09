(cast3-file
  (interface "NoBegin"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "NoBegin" (exports "NoBegin")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) 0))))))
