(cast3-file
  (generic-interface "GenMod" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (module "GenMod" (exports "GenMod")
    (reveal (id T) (process
      (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f (id W) ()) none)) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
