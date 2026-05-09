(cast3-file
  (interface "RecordNested"
    (type-def point (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-def rect (record-type
        (field "origin" (id point))
        (field "size" (id point))))))
