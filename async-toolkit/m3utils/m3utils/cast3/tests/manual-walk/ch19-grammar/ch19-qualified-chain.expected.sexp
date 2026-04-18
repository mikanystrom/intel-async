(cast3-file
  (interface "A"
    (type-def "T" (bits-type (int-lit 8))))
  (interface "B"
    (import "A")
    (type-def "S" (qualified-type "A" "T"))))
