(cast3-file
  (interface "Provider"
    (type-opaque T (process-type
        (port Out + (integer #f #f 8 (0 255))))))
  (module "Provider" (exports "Provider")
    (reveal (id T) (process
      (chp
        (send (id Out) 42))))))
