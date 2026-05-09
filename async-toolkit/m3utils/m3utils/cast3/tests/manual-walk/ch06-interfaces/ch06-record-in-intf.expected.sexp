(cast3-file
  (interface "RecordIntf"
    (type-def pair (record-type
        (field "fst" (integer #f #f 8 (0 255)))
        (field "snd" (integer #f #f 8 (0 255)))))
    (type-opaque T (process-type
        (port L - (id pair))
        (port R + (id pair))))))
