(cast3-file
  (interface "HexLiteral"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "HexLiteral" (exports "HexLiteral")
    (reveal "T" (process
      (chp
        (chp-block (send (ident "R") (hex-lit 255))))))))
