(cast3-file
  (interface "F01Bits"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F01Bits" (exports "F01Bits")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (assign (ident "x") (int-lit 42)) (send (ident "R") (ident "x"))))))))
