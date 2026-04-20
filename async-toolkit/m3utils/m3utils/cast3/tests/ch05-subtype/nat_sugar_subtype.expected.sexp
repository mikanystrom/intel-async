(cast3-file
  (interface "NatSugarSubtype"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NatSugarSubtype" (exports "NatSugarSubtype")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-type (int-lit 0) (int-lit 255))) (seq (assign (ident "a") (int-lit 100)) (assign (ident "b") (ident "a")) (assign (ident "a") (ident "b")) (send (ident "R") (ident "a"))))))))))
