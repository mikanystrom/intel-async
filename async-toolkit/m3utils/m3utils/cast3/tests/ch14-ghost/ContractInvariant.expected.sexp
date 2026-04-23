(cast3-file
  (generic-interface "ContractInvariant" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "Count" + (nat-sugar-type (ident "W")))))
    (ghost-var "n" (nat-unbounded))
    (invariant "bounded" (lt (ident "n") (exp (int-lit 2) (ident "W"))))))
