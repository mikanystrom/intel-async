(cast3-file
  (interface "RecordBasic"
    (type-def header (record-type
        (field "src" (integer #f #f 8 (0 255)))
        (field "dst" (integer #f #f 8 (0 255)))
        (field "data" (integer #f #f 32 ()))))))
