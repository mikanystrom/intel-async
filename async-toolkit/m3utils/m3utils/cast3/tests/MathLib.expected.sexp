(cast3-file
  (interface "MathLib"
    (func-def "min"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ())
      (nondet-if
                (guard (<= (id a) (id b))
                  (assign (id min) (id a)))
                (guard (> (id a) (id b))
                  (assign (id min) (id b)))))
    (func-def "max"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ())
      (nondet-if
                (guard (>= (id a) (id b))
                  (assign (id max) (id a)))
                (guard (< (id a) (id b))
                  (assign (id max) (id b)))))
    (const-def "LIMIT" (apply (id min) 100 255))
    (const-def "RANGE" (apply (id max) 0 (- (id LIMIT) 50)))))
