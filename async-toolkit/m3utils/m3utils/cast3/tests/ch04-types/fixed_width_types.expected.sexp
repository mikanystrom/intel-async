(cast3-file
  (interface "FixedWidthTypes"
    (type-def "byte" (bits-type (int-lit 8)))
    (type-def "flag" (bool-type))
    (type-def "state" (enum-type "idle" "run" "done"))
    (type-def "header" (record-type
        (field "tag" (bits-type (int-lit 4)))
        (field "data" (bits-type (int-lit 12)))))
    (type-opaque "T" (process-type
        (port "A" - (named-type "byte"))
        (port "B" - (named-type "flag"))
        (port "C" - (named-type "state"))
        (port "D" - (named-type "header"))
        (port "R" + (bits-type (int-lit 16)))))))
