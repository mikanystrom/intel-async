(cast3-file
  (interface "BitsNatArith"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitsNatArith" (exports "BitsNatArith")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (send (ident "R") (add (ident "a") (ident "b")))))))))))
