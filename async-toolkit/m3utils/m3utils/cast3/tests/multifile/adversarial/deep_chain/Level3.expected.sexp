(cast3-file
  (interface "Level3"
    (import "Level2")
    (type-def "T" (qualified-type "Level2" "T"))
    (const-def "VAL" (add (field-access (ident "Level2") "VAL") (int-lit 1)))))
