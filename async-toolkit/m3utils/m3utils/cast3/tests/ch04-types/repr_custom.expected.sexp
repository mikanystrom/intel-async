(cast3-file
  (interface "ReprCustom"
    (type-def "state" (enum-type "idle" "run" "done"))
    (type-def "s_cust" (represents-type (named-type "state") (encoding-explicit ("idle" 0) ("run" 1) ("done" 3))))))
