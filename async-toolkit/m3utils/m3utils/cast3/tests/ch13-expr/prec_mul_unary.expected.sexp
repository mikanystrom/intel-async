(cast3-file
  (interface "PrecMulUnary"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecMulUnary" (exports "PrecMulUnary")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (mul (int-lit 2) (neg (int-lit 3))) (int-lit 10)))))))))))
