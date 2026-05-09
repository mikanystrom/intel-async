(cast3-file
  (interface "SharedReadOnly"
    (type-opaque T (process-type
        (strap-port cfg - (integer #f #f 5 (0 31)))
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "SharedReadOnly" (exports "SharedReadOnly")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (+ (id x) (id cfg))))))))))))
