(cast3-file
  (interface "CondNested"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "CondNested" (exports "CondNested")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (send (id R) (cond-expr (> (id x) 10) (cond-expr (> (id x) 20) 2 1) 0)))))))))
