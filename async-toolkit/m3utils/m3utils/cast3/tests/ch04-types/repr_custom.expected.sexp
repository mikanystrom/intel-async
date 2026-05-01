(cast3-file
  (interface "ReprCustom"
    (type-def "state" (enum-type "idle" "run" "done"))
    (type-def "s_cust" (represents-type (ident "state") (encoding-explicit ("state.idle" 0) ("state.run" 1) ("state.done" 3))))))
