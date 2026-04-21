(cast3-file
  (interface "MultiDecl"
    (const-def "W" (int-lit 8))
    (type-def "word" (bits-type (ident "W")))
    (type-opaque "T" (process-type
        (port "L" - (ident "word"))
        (port "R" + (ident "word"))))
    (func-forward "id"
      (formals (formal "x" - (ident "word")))
      (ident "word"))))
