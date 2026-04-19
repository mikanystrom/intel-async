(cast3-file
  (interface "BitsNatLocal"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8))))))
  (module "BitsNatLocal" (exports "BitsNatLocal")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 255))) (var-decl "y" (bits-type (int-lit 8))) (recv (ident "L") (ident "y")) (assign (ident "x") (ident "y"))))))))
