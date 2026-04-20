(cast3-file
  (interface "IfA"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "IfB"
    (const-def "VAL" (int-lit 42)))
  (module "Multi" (exports "Multi")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (int-lit 0)))))))
