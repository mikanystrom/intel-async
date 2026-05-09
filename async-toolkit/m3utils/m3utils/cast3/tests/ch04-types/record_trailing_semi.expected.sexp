(cast3-file
  (interface "RecordTrailingSemi"
    (type-def packet (record-type
        (field "src" (integer #f #f 8 (0 255)))
        (field "dst" (integer #f #f 8 (0 255)))
        (field "data" (integer #f #f 32 ()))))))
