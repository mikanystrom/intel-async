(cast3-file
  (module "MBI" (exports "MBI")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (int-lit 0))))))
  (interface "MBI"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
