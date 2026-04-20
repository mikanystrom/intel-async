(cast3-file
  (interface "Exponentiation"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded)))))
  (module "Exponentiation" (exports "Exponentiation")
    (reveal "(ident "T")" (process
      (chp
        (seq (send (ident "R") (exp (int-lit 2) (exp (int-lit 3) (int-lit 2)))) (send (ident "R") (exp (int-lit 2) (int-lit 10)))))))))
