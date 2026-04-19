(cast3-file
  (interface "ReprOrd"
    (type-def "state" (enum-type "idle" "run" "done"))
    (type-def "s_ord" (represents-type (named-type "state") (encoding-named "ord")))))
