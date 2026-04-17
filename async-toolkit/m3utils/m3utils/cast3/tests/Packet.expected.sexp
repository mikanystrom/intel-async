(cast3-file
  (interface "Packet"
    (type-def "header" (record-type
        (field "src" (bits-type (int-lit 8)))
        (field "dst" (bits-type (int-lit 8)))
        (field "len" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "In" - (named-type "header"))
        (port "Out" + (named-type "header"))))))
