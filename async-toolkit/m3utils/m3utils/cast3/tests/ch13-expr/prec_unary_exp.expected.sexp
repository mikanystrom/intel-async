(cast3-file
  (interface "PrecUnaryExp"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "PrecUnaryExp" (exports "PrecUnaryExp")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (add (neg (exp (int-lit 2) (int-lit 3))) (int-lit 12)))))))))
