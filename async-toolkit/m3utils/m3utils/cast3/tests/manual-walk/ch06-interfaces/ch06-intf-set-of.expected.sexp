(cast3-file
  (interface "SetIntf"
    (type-def "op" (enum-type "ADD" "SUB" "MUL"))
    (const-def "arith_ops" (set-literal (named-type "op") "ADD" "SUB" "MUL"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
