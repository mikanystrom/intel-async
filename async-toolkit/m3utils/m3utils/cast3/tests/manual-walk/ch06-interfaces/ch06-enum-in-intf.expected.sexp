(cast3-file
  (interface "EnumIntf"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
