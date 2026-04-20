(cast3-file
  (interface "ReprOnehot"
    (type-def "state" (enum-type "idle" "run" "done"))
    (type-def "s_oh" (represents-type (ident "state") (encoding-named "onehot")))))
