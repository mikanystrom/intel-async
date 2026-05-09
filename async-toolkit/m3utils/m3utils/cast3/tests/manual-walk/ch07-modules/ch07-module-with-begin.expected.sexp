(cast3-file
  (interface "WithBegin"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "WithBegin" (exports "WithBegin")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) 0))))))
