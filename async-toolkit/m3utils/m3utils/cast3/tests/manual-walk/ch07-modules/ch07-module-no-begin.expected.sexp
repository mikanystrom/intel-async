(cast3-file
  (interface "NoBegin"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NoBegin" (exports "NoBegin")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (int-lit 0)))))))
