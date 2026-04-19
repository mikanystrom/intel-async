(cast3-file
  (interface "WarnBitsToNat"
    (type-opaque "T" (process-type
        (port "R" + (nat-type (int-lit 0) (int-lit 255))))))
  (module "WarnBitsToNat" (exports "WarnBitsToNat")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (nat-type (int-lit 0) (int-lit 255))) (assign (ident "x") (int-lit 200)) (assign (ident "y") (ident "x")) (send (ident "R") (ident "y"))))))))
