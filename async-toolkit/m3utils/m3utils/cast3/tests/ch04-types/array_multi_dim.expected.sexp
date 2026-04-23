(cast3-file
  (interface "ArrayMultiDim"
    (type-def "matrix" (array-type (subrange-type (int-lit 0) (int-lit 3)) (array-type (subrange-type (int-lit 0) (int-lit 3)) (nat-sugar-type (int-lit 8)))))
    (type-def "open_2d" (open-array-type (array-type (subrange-type (int-lit 0) (int-lit 3)) (nat-sugar-type (int-lit 8)))))))
