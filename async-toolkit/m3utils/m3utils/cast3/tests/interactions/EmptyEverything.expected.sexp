(cast3-file
  (interface "EmptyEverything"
    (type-def "empty_rec" (record-type))
    (type-def "empty_enum" (enum-type))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EmptyEverything" (exports "EmptyEverything")
    (reveal "(ident "T")" (process
      (chp
        (skip))))))
