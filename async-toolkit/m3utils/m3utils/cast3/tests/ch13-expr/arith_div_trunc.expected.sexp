(cast3-file
  (interface "ArithDivTrunc"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ArithDivTrunc" (exports "ArithDivTrunc")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "r" (bits-type (int-lit 16))) (seq (assign (ident "r") (div (int-lit 7) (int-lit 2))) (send (ident "R") (ident "r"))))))))))
