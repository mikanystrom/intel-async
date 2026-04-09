(cast3-file
  (interface "Encoding"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "oh_color" (represents-type (named-type "color") (encoding-named "onehot")))
    (type-def "gray_state" (represents-type (named-type "state") (encoding-named "gray")))
    (type-def "custom" (represents-type (named-type "color") (encoding-explicit ("red" 0) ("green" 5) ("blue" 10))))))
