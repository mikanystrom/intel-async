(cast3-file
  (interface "ModExports"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ModExports" (exports "ModExports")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) 42))))))
