(cast3-file
  (interface "RecordMultiField"
    (type-def "pair" (record-type
        (field "x" (nat-sugar-type (int-lit 8))) (field "y" (nat-sugar-type (int-lit 8)))))))
