(cast3-file
  (interface "EmptyChp"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EmptyChp" (exports "EmptyChp")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (skip)))))))
