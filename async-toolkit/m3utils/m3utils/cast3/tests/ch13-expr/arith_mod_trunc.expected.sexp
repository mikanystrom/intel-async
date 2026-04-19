(cast3-file
  (interface "ArithModTrunc"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ArithModTrunc" (exports "ArithModTrunc")
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (bits-type (int-lit 16))) (chp-block (seq (assign (ident "r") (mod (int-lit 7) (int-lit 2))) (send (ident "R") (ident "r"))))))))))
