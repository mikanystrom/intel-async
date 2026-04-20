(cast3-file
  (interface "BasedLiteral"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BasedLiteral" (exports "BasedLiteral")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (int-lit 255))))))))
