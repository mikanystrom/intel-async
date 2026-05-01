(cast3-file
  (interface "Encoding"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "oh_color" (represents-type (ident "color") (encoding-named "onehot")))
    (type-def "gray_state" (represents-type (ident "state") (encoding-named "gray")))
    (type-def "custom" (represents-type (ident "color") (encoding-explicit ("color.red" 0) ("color.green" 5) ("color.blue" 10))))))
