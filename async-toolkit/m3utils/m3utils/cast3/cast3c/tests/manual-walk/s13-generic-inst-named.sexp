(cast3-file
  (generic-interface "Stage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W")))
        (port "R" + (nat-sugar-type (ident "W"))))))
  (interface-inst "S13GenericInstNamed" "Stage" (actuals (named-actual "W" (int-lit 8)))))
