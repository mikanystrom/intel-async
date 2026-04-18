(cast3-file
  (interface "WithBegin"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "WithBegin" (exports "WithBegin")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (int-lit 0)))))))
