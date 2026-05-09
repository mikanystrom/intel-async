(cast3-file
  (interface "ShortCircuitAnd"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "ShortCircuitAnd" (exports "ShortCircuitAnd")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (send (id R) (apply (id b2i) (&& #f (> (id x) 0)))))))))))
