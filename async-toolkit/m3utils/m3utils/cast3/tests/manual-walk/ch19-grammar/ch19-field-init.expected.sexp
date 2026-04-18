(cast3-file
  (interface "FieldInit"
    (type-def "T" (record-type
        (field "x" (nat-sugar-type (int-lit 8)) (int-lit 0))
        (field "y" (nat-sugar-type (int-lit 8)) (int-lit 255))))))
