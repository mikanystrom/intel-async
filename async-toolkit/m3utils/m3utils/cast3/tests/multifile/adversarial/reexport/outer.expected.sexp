(cast3-file
  (interface "Outer"
    (import "Middle")
    (type-def "MyWord" (qualified-type "Middle" "word"))
    (const-def "MySize" (field-access (ident "Middle") "SIZE"))))
