(cast3-file
  (interface "ArithModTrunc"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ArithModTrunc" (exports "ArithModTrunc")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "r" (bits-type (int-lit 16))) (seq (assign (ident "r") (mod (int-lit 7) (int-lit 2))) (send (ident "R") (ident "r"))))))))))
