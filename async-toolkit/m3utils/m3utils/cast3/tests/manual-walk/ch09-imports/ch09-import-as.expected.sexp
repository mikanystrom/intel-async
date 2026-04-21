(cast3-file
  (interface "LongName"
    (const-def "VAL" (int-lit 99)))
  (interface "User"
    (import-as (ident "LongName") "L")
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
