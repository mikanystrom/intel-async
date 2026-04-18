(cast3-file
  (generic-interface "GenericEnumRepr" (params (param-nat "W"))
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (named-type "color") (encoding-named "onehot")))
    (type-opaque "T" (process-type
        (port "L" - (named-type "color_enc"))
        (port "R" + (named-type "color_enc"))))))
