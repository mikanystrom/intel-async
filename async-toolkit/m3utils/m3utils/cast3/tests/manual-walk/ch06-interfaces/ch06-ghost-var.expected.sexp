(cast3-file
  (interface "GhostVarIntf"
    (ghost-var "total" (nat-unbounded))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))))))
