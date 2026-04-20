(cast3-file
  (interface "PragmaSerialize"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PragmaSerialize" (exports "PragmaSerialize")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (pragma "serialize" ((ident "A") (ident "B"))) (send (ident "R") (add (ident "a") (ident "b"))))))))))))
