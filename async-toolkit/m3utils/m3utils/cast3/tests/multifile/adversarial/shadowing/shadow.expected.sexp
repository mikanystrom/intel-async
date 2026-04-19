(cast3-file
  (interface "Shadow"
    (import "Base")
    (type-def "T" (bits-type (int-lit 16)))
    (const-def "M" (field-access (ident "Base") "N"))))
