(cast3-file
  (interface "Level2"
    (import "Level1")
    (type-def "T" (qualified-type "Level1" "T"))
    (const-def "VAL" (add (field-access (ident "Level1") "VAL") (int-lit 1)))))
