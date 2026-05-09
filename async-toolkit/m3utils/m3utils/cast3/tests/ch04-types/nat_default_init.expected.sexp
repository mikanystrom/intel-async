(cast3-file
  (interface "NatDefaultInit"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "NatDefaultInit" (exports "NatDefaultInit")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (send (id R) (id x))))))))
