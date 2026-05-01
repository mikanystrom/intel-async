(cast3-file
  (interface "SetConstant"
    (type-def "opfield" (enum-type "OP_BEQ" "OP_BNE" "OP_BLEZ" "OP_BGTZ" "OP_LB" "OP_LH" "OP_LW" "OP_LBU" "OP_LHU"))
    (const-def "branch_ops" (set-literal (ident "opfield") "opfield.OP_BEQ" "opfield.OP_BNE" "opfield.OP_BLEZ" "opfield.OP_BGTZ"))
    (const-def "load_ops" (set-literal (ident "opfield") "opfield.OP_LB" "opfield.OP_LH" "opfield.OP_LW" "opfield.OP_LBU" "opfield.OP_LHU"))))
