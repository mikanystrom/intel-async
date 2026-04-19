(cast3-file
  (interface "Level1"
    (import "Level0")
    (type-def "T" (qualified-type "Level0" "T"))
    (const-def "VAL" (add (field-access (ident "Level0") "VAL") (int-lit 1)))))
