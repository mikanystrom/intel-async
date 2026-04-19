(cast3-file
  (interface "OpArithmetic"
    (const-def "a" (add (int-lit 10) (int-lit 3)))
    (const-def "b" (sub (int-lit 10) (int-lit 3)))
    (const-def "c" (mul (int-lit 10) (int-lit 3)))
    (const-def "d" (div (int-lit 10) (int-lit 3)))
    (const-def "e" (mod (int-lit 10) (int-lit 3)))
    (const-def "f" (exp (int-lit 2) (int-lit 8)))))
