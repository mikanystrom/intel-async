(cast3-file
  (interface "NondetValue"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "NondetValue" (exports "NondetValue")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (nondet))))))))
