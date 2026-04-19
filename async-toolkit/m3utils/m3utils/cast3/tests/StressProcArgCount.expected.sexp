(cast3-file
  (interface "StressProcArgCount"
    (func-def "add2"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "add2") (add (ident "a") (ident "b"))))
    (const-def "BAD" (call "add2" (int-lit 1) (int-lit 2) (int-lit 3)))))
