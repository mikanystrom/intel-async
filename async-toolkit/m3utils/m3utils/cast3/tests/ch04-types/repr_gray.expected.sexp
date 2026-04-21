(cast3-file
  (interface "ReprGray"
    (type-def "state" (enum-type "idle" "run" "done"))
    (type-def "s_gray" (represents-type (ident "state") (encoding-named "gray")))))
