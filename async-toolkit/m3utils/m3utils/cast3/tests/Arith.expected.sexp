(cast3-file
  (generic-interface "Arith" (params (param-nat "W"))
    (type-def "word" (integer #f #f (id W) ()))
    (const-def "MASK" (- (** 2 (id W)) 1))
    (const-def "ZERO" 0)
    (func-def "saturate"
      (formals (formal "x" - (integer #f #f () ())) (formal "limit" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id saturate) (id x)))
    (type-opaque "T" (process-type
        (port "A" - (id word))
        (port "B" - (id word))
        (port "S" + (id word))))))
