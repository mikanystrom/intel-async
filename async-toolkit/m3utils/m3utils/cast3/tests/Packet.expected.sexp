(cast3-file
  (interface "Packet"
    (type-def "header" (record-type
        (field "src" (integer #f #f 8 ()))
        (field "dst" (integer #f #f 8 ()))
        (field "len" (integer #f #f 8 (0 255)))))
    (type-opaque "T" (process-type
        (port "In" - (id header))
        (port "Out" + (id header))))))
