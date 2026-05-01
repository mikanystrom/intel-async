(cast3-file
  (interface "StressProcArgCount"
    (func-def "add2"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id add2) (+ (id a) (id b))))
    (const-def "BAD" (apply (id add2) 1 2 3))))
