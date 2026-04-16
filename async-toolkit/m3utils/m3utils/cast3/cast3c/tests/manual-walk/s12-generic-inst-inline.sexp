(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W"))))))
  (interface-inst "S12GenericInstInline" "Stage" (actuals (int-lit 8))))
