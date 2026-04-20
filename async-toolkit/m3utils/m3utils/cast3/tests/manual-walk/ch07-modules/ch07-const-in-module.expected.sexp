(cast3-file
  (interface "ConstMod"
    (const-def "WIDTH" (int-lit 8))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (ident "WIDTH"))))))
  (module "ConstMod" (exports "ConstMod")
    (const-def "HALF" (div (ident "WIDTH") (int-lit 2)))
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (ident "WIDTH"))))
      (chp
        (send (ident "R") (ident "HALF")))))))
