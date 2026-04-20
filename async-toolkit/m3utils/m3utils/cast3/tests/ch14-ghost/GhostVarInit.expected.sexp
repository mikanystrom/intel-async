(cast3-file
  (interface "GhostVarInit"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "count" (nat-unbounded)))
  (module "GhostVarInit" (exports "GhostVarInit")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (seq (ghost-assign (ident "count") (int-lit 0)) (ghost-assign (ident "count") (add (ident "count") (int-lit 1))) (send (ident "R") (int-lit 1))))))))
