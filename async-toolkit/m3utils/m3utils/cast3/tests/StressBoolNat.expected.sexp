(cast3-file
  (interface "StressBoolNat"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "StressBoolNat" (exports "StressBoolNat")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "b" (bool-type)) (seq (assign (ident "b") (bool-lit #t)) (assign (ident "x") (ident "b")) (send (ident "R") (ident "x"))))))))))
