(cast3-file
  (interface "ProcNested"
    (func-forward "inner"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (func-forward "outer"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcNested" (exports "ProcNested")
    (func-def "inner"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (assign (ident "inner") (add (ident "x") (int-lit 1))))
    (func-def "outer"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (assign (ident "outer") (add (call "inner" (ident "x")) (call "inner" (add (ident "x") (int-lit 1))))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "outer" (ident "v"))))))))))))
