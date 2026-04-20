(cast3-file
  (interface "ExpRightAssoc"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ExpRightAssoc" (exports "ExpRightAssoc")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (exp (int-lit 2) (exp (int-lit 3) (int-lit 2))))))))))
