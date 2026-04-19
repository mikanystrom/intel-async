(cast3-file
  (interface "ArrayOfRecord"
    (type-def "entry" (record-type
        (field "key" (bits-type (int-lit 16)))
        (field "value" (bits-type (int-lit 16)))))
    (type-def "table" (array-type (int-lit 0) (int-lit 15) (named-type "entry")))))
