(cast3-file
  (interface "BitsNatLocal"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ())))))
  (module "BitsNatLocal" (exports "BitsNatLocal")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "y" (integer #f #f 8 ())) (seq (recv (id L) (id y)) (assign (id x) (id y))))))))))
