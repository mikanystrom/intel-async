(cast3-file
  (interface "PrecChain"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded)))))
  (module "PrecChain" (exports "PrecChain")
    (reveal "(ident "T")" (process
      (chp
        (send (ident "R") (add (mul (neg (exp (neg (int-lit 2)) (int-lit 3))) (int-lit 4)) (int-lit 5))))))))
