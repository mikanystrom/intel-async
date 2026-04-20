(cast3-file
  (interface "OctLiteral"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "OctLiteral" (exports "OctLiteral")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (int-lit 63))))))))
