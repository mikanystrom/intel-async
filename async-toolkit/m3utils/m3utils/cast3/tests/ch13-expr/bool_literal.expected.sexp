(cast3-file
  (interface "BoolLiteral"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BoolLiteral" (exports "BoolLiteral")
    (reveal "T" (process
      (chp
        (chp-block (send (ident "R") (add (b2i (bool-lit #t)) (b2i (bool-lit #f))))))))))
