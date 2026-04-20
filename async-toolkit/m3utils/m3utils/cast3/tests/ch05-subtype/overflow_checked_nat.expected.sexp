(cast3-file
  (interface "OverflowCheckedNat"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OverflowCheckedNat" (exports "OverflowCheckedNat")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (seq (assign (ident "a") (int-lit 100)) (send (ident "R") (ident "a"))))))))))
