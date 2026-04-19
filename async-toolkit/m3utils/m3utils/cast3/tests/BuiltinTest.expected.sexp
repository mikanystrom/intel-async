(cast3-file
  (interface "BuiltinTest"
    (const-def "LOG2_8" (log2 (int-lit 8)))
    (const-def "LOG2_1024" (log2 (int-lit 1024)))
    (const-def "LOG2_1" (log2 (int-lit 1)))
    (const-def "MAX_VAL" (max (int-lit 42) (int-lit 99)))
    (const-def "MIN_VAL" (min (int-lit 42) (int-lit 99)))
    (const-def "ABS_VAL" (abs (neg (int-lit 7))))
    (func-external "pow"
      (formals (formal "base" - (nat-unbounded)) (formal "exp" - (nat-unbounded)))
      (nat-unbounded))
    (const-def "TWO_TO_8" (call "pow" (int-lit 2) (int-lit 8)))
    (const-def "B2I_TRUE" (b2i (bool-lit #t)))
    (const-def "I2B_ONE" (i2b (int-lit 1)))
    (const-def "ADDR_BITS" (log2 (int-lit 4096)))
    (const-def "DATA_MAX" (sub (call "pow" (int-lit 2) (ident "ADDR_BITS")) (int-lit 1)))
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (ident "ADDR_BITS")))
        (port "D" + (nat-sugar-type (ident "DATA_MAX")))))))
