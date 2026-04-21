(cast3-file
  (interface "RecordNested"
    (type-def "point" (record-type
        (field "x" (nat-sugar-type (int-lit 16)))
        (field "y" (nat-sugar-type (int-lit 16)))))
    (type-def "rect" (record-type
        (field "origin" (ident "point"))
        (field "size" (ident "point"))))))
