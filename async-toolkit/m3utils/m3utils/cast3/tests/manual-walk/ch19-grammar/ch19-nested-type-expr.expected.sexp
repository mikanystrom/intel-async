(cast3-file
  (interface "NestedType"
    (type-def "T" (array-type (subrange-type (int-lit 0) (int-lit 3)) (array-type (subrange-type (int-lit 0) (int-lit 7)) (bits-type (int-lit 8)))))))
