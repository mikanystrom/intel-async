(cast3-file
  (interface "Level4"
    (import "Level3")
    (type-def "T" (qualified-type "Level3" "T"))
    (const-def "VAL" (add (field-access (ident "Level3") "VAL") (int-lit 1)))))
