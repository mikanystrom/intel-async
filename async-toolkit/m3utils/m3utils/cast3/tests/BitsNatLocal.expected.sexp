(cast3-file
  (interface "BitsNatLocal"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8))))))
  (module "BitsNatLocal" (exports "BitsNatLocal")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 255))) (var-decl "y" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "y")) (assign (ident "x") (ident "y"))))))))))
