(cast3-file
  (interface "BitsNatMutual"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "BitsNatMutual" (exports "BitsNatMutual")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "b" (bits-type (int-lit 8))) (var-decl "n" (nat-sugar-type (int-lit 8))) (seq (assign (ident "b") (int-lit 42)) (assign (ident "n") (ident "b")) (assign (ident "b") (ident "n")) (send (ident "R") (ident "n"))))))))))
