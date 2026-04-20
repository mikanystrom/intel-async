(cast3-file
  (interface "ProcNested"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcNested" (exports "ProcNested")
    (func-def "inner"
      (formals (formal "y" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "inner") (mul (ident "y") (int-lit 2))))
    (func-def "outer"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "outer") (add (call "inner" (ident "x")) (int-lit 1))))
    (reveal "(ident "T")" (process
      (chp
        (send (ident "R") (call "outer" (int-lit 5))))))))
