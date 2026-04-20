(cast3-file
  (interface "BoolLiteral"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BoolLiteral" (exports "BoolLiteral")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (add (call "b2i" (bool-lit #t)) (call "b2i" (bool-lit #f))))))))))
