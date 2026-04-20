(cast3-file
  (interface "UnaryOps"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "UnaryOps" (exports "UnaryOps")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (add (add (pos (ident "x")) (neg (int-lit 1))) (bit-not (int-lit 0))) (int-lit 2)))))))))))
