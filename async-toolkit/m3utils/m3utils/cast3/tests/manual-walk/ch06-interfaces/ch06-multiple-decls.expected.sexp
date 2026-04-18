(cast3-file
  (interface "MultiDecl"
    (const-def "W" (int-lit 8))
    (type-def "word" (bits-type (ident "W")))
    (type-opaque "T" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word"))))
    (func-forward "id"
      (formals (formal "x" - (named-type "word")))
      (named-type "word"))))
