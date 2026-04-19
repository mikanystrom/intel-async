(cast3-file
  (interface "RecordBasic"
    (type-def "header" (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))
        (field "data" (bits-type (int-lit 32)))))))
