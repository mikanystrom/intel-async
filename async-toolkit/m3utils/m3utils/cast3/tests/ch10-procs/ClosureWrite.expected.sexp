(cast3-file
  (interface "ClosureWrite"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ClosureWrite" (exports "ClosureWrite")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "count" (nat-sugar-type (int-lit 8))) (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (assign (ident "count") (int-lit 0)) (loop
          (seq (recv (ident "L") (ident "v")) (assign (ident "count") (add (ident "count") (int-lit 1))) (send (ident "R") (ident "count"))))))))))))
