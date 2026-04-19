(cast3-file
  (interface "Middle"
    (import "Inner")
    (type-def "word" (qualified-type "Inner" "word"))
    (const-def "SIZE" (field-access (ident "Inner") "SIZE"))))
