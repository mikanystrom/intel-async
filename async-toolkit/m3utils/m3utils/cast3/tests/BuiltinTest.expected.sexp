(cast3-file
  (interface "BuiltinTest"
    (func-external "max"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded))
    (func-external "min"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)))
      (nat-unbounded))
    (const-def "LOG2_8" (log2 (int-lit 8)))
    (const-def "LOG2_1024" (log2 (int-lit 1024)))
    (const-def "LOG2_1" (log2 (int-lit 1)))
    (const-def "MAX_VAL" (call (ident "max") (int-lit 42) (int-lit 99)))
    (const-def "MIN_VAL" (call (ident "min") (int-lit 42) (int-lit 99)))
    (func-external "pow"
      (formals (formal "base" - (nat-unbounded)) (formal "exp" - (nat-unbounded)))
      (nat-unbounded))
    (const-def "TWO_TO_8" (call (ident "pow") (int-lit 2) (int-lit 8)))
    (func-external "abs"
      (formals (formal "n" - (int-unbounded)))
      (nat-unbounded))
    (const-def "ADDR_BITS" (log2 (int-lit 4096)))
    (const-def "DATA_MAX" (sub (call (ident "pow") (int-lit 2) (ident "ADDR_BITS")) (int-lit 1)))
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (ident "ADDR_BITS")))
        (port "D" + (nat-sugar-type (ident "DATA_MAX")))))))
