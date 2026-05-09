(cast3-file
  (generic-interface "Buf" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (module "Buf" (exports "Buf")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f (id W) ()) none)) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
