(cast3-file
  (interface "BitrangeExpr"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitrangeExpr" (exports "BitrangeExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (bit-range (ident "x") (int-lit 7) (int-lit 4)))))))))))
