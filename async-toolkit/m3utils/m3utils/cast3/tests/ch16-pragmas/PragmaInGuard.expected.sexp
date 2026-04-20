(cast3-file
  (interface "PragmaInGuard"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PragmaInGuard" (exports "PragmaInGuard")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (det-sel
                (guard (probe (ident "A"))
                  (seq (recv (ident "A") (ident "x")) (pragma "max_cycles" ((int-lit 2))) (send (ident "R") (ident "x"))))
                (guard (probe (ident "B"))
                  (seq (recv (ident "B") (ident "x")) (pragma "max_cycles" ((int-lit 3))) (send (ident "R") (ident "x")))))))))))))
