(cast3-file
  (interface "ProcessEmptyChp"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessEmptyChp" (exports "ProcessEmptyChp")
    (reveal (ident "T") (process
      (chp
        (skip))))))
