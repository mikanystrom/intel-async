(cast3-file
  (interface "BuiltinTest"
    (const-def "LOG2_8" (apply (id log2) 8))
    (const-def "LOG2_1024" (apply (id log2) 1024))
    (const-def "LOG2_1" (apply (id log2) 1))
    (const-def "MAX_VAL" (apply (id max) 42 99))
    (const-def "MIN_VAL" (apply (id min) 42 99))
    (const-def "ABS_VAL" (apply (id abs) (- 7)))
    (func-external "pow"
      (formals (formal "base" - (integer #f #f () ())) (formal "exp" - (integer #f #f () ())))
      (integer #f #f () ()))
    (const-def "TWO_TO_8" (apply (id pow) 2 8))
    (const-def "B2I_TRUE" (apply (id b2i) #t))
    (const-def "I2B_ONE" (apply (id i2b) 1))
    (const-def "ADDR_BITS" (apply (id log2) 4096))
    (const-def "DATA_MAX" (- (apply (id pow) 2 (id ADDR_BITS)) 1))
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f (id ADDR_BITS) ()))
        (port "D" + (integer #f #f (id DATA_MAX) ()))))))
