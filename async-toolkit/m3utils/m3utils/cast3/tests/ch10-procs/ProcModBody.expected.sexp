(cast3-file
  (interface "ProcModBody"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcModBody" (exports "ProcModBody")
    (func-def "double"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "double") (add (ident "x") (ident "x"))))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (call "double" (int-lit 21))))))))
