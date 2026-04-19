(cast3-file
  (interface "A"
    (import "B")
    (import "C")
    (type-def "Combined" (qualified-type "B" "BT"))))
