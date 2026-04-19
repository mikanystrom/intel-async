(cast3-file
  (interface "QualifiedTypeLib"
    (type-def "word" (bits-type (int-lit 32))))
  (interface "QualifiedTypeUser"
    (import "QualifiedTypeLib")
    (type-opaque "T" (process-type
        (port "L" - (qualified-type "QualifiedTypeLib" "word"))
        (port "R" + (qualified-type "QualifiedTypeLib" "word"))))))
