(cast3-file
  (module "BitsNatAssign" (exports "BitsNatAssign")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 42)) (assign (ident "b") (ident "a"))))))))))
