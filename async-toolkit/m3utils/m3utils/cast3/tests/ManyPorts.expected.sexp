(cast3-file
  (interface "ManyPorts"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "header" (record-type
        (field "src" (bits-type (int-lit 8)))
        (field "dst" (bits-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 16)))
        (port "C" - (bool-type))
        (port "D" - (ident "header"))
        (port "E" - (ident "color"))
        (port "R" + (nat-sugar-type (int-lit 32)))))))
