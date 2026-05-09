(cast3-file
  (interface "ArrayOfRecord"
    (type-def entry (record-type
        (field "key" (integer #f #f 16 ()))
        (field "value" (integer #f #f 16 ()))))
    (type-def table (array-type (subrange-type 0 15) (id entry)))))
