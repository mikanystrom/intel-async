(cast3-file
  (interface "BitsNatArith"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 ())))))
  (module "BitsNatArith" (exports "BitsNatArith")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (send (id R) (+ (id a) (id b))))))))))
