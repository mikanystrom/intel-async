(cast3-file
  (interface "ProcElabTime"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcElabTime" (exports "ProcElabTime")
    (func-def "square"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "square") (mul (ident "x") (ident "x"))))
    (const-def "LIMIT" (call "square" (int-lit 10)))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (ident "LIMIT")))))))
