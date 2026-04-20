(cast3-file
  (interface "GhostVar"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "total" (nat-unbounded)))
  (module "GhostVar" (exports "GhostVar")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (ghost-assign (ident "total") (int-lit 0)) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "total") (add (ident "total") (ident "x"))) (send (ident "R") (ident "x"))))))))))))
