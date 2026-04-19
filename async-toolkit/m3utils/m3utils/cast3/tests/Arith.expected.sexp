(cast3-file
  (generic-interface "Arith" (params (param-nat "W"))
    (type-def "word" (bits-type (ident "W")))
    (const-def "MASK" (sub (exp (int-lit 2) (ident "W")) (int-lit 1)))
    (const-def "ZERO" (int-lit 0))
    (func-def "saturate"
      (formals (formal "x" - (nat-unbounded)) (formal "limit" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "saturate") (ident "x")))
    (type-opaque "T" (process-type
        (port "A" - (named-type "word"))
        (port "B" - (named-type "word"))
        (port "S" + (named-type "word"))))))
