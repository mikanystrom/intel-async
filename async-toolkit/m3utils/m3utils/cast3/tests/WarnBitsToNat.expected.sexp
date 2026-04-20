(cast3-file
  (interface "WarnBitsToNat"
    (type-opaque "T" (process-type
        (port "R" + (nat-type (int-lit 0) (int-lit 255))))))
  (module "WarnBitsToNat" (exports "WarnBitsToNat")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (nat-type (int-lit 0) (int-lit 255))) (seq (assign (ident "x") (int-lit 200)) (assign (ident "y") (ident "x")) (send (ident "R") (ident "y"))))))))))
