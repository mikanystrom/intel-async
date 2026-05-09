(cast3-file
  (interface "NatUnbounded"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "NatUnbounded" (exports "NatUnbounded")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f () ()) none)) (sequence (assign (id x) 999999) (send (id R) (% (id x) 256)))))))))
