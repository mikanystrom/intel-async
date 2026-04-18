(cast3-file
  (interface "RecordIntf"
    (type-def "pair" (record-type
        (field "fst" (nat-sugar-type (int-lit 8)))
        (field "snd" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "L" - (named-type "pair"))
        (port "R" + (named-type "pair"))))))
