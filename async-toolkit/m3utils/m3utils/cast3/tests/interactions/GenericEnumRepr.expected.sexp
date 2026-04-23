(cast3-file
  (generic-interface "GenericEnumRepr" (params (param-nat "W"))
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (ident "color") (encoding-named "onehot")))
    (type-opaque "T" (process-type
        (port "L" - (ident "color_enc"))
        (port "R" + (ident "color_enc"))))))
