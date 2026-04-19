(cast3-file
  (interface "ProcAbort"
    (func-def "classify"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (sel
                (guard (eq (ident "x") (int-lit 1))
                  (assign (ident "classify") (int-lit 10)))
                (guard (eq (ident "x") (int-lit 2))
                  (assign (ident "classify") (int-lit 20)))))
    (const-def "A" (call (ident "classify") (int-lit 1)))))
