(cast3-file
  (interface "MathLib"
    (func-def "min"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded)
      (sel
                (guard (le (ident "a") (ident "b"))
                  (assign (ident "min") (ident "a")))
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "min") (ident "b")))))
    (func-def "max"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded)
      (sel
                (guard (ge (ident "a") (ident "b"))
                  (assign (ident "max") (ident "a")))
                (guard (lt (ident "a") (ident "b"))
                  (assign (ident "max") (ident "b")))))
    (const-def "LIMIT" (call (ident "min") (int-lit 100) (int-lit 255)))
    (const-def "RANGE" (call (ident "max") (int-lit 0) (sub (ident "LIMIT") (int-lit 50))))))
