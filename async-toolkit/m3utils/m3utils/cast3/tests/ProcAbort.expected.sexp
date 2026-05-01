(cast3-file
  (interface "ProcAbort"
    (func-def "classify"
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id classify) 10))
    (const-def "A" 10)))
