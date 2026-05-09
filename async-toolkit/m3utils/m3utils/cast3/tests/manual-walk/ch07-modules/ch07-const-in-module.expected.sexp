(cast3-file
  (interface "ConstMod"
    (const-def WIDTH 8)
    (type-opaque T (process-type
        (port R + (integer #f #f (id WIDTH) ())))))
  (module "ConstMod" (exports "ConstMod")
    (const-def HALF (/ (id WIDTH) 2))
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f (id WIDTH) ())))
      (chp
        (send (id R) (id HALF)))))))
