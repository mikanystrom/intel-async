(cast3-file
  (interface "ProcAbort"
    (func-def "classify"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "classify") (int-lit 10)))
    (const-def "A" (int-lit 10))))
