(cast3-file
  (interface "BinLiteral"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BinLiteral" (exports "BinLiteral")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (int-lit 170))))))))
