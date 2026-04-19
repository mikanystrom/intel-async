(cast3-file
  (interface "Middle"
    (import "Base")
    (type-def "pair" (record-type
        (field "a" (qualified-type "Base" "value"))
        (field "b" (qualified-type "Base" "value"))))))
