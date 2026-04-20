(cast3-file
  (interface "ExpOperator"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ExpOperator" (exports "ExpOperator")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (exp (int-lit 2) (int-lit 10)))))))))
