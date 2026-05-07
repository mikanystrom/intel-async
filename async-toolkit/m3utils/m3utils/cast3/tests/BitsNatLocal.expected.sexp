(cast3-file
  (interface "BitsNatLocal"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ())))))
  (module "BitsNatLocal" (exports "BitsNatLocal")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id y) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id y)) (assign (id x) (id y)))))))))
