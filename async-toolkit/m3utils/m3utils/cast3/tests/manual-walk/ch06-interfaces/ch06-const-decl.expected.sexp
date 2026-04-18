(cast3-file
  (interface "ConstDecl"
    (const-def "WIDTH" (int-lit 32))
    (const-def "MASK" (sub (exp (int-lit 2) (ident "WIDTH")) (int-lit 1)))))
