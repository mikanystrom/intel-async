(cast3-file
  (interface "Contracts"
    (ghost-var "n" (nat-unbounded))
    (assume "bounded" (lt (ident "n") (int-lit 256)))
    (guarantee "positive" (ge (ident "n") (int-lit 0)))
    (invariant "stable" (eq (ident "n") (ident "n")))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))))))
