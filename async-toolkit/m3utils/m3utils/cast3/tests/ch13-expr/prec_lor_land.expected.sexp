(cast3-file
  (interface "PrecLorLand"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PrecLorLand" (exports "PrecLorLand")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (send (id R) (apply (id b2i) (|| (== (id x) 1) (&& (== (id x) 2) (== (id x) 3))))))))))))
