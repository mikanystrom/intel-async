(cast3-file
  (interface "OpShift"
    (const-def "a" (lshift (int-lit 1) (int-lit 8)))
    (const-def "b" (rshift (int-lit 256) (int-lit 4)))))
