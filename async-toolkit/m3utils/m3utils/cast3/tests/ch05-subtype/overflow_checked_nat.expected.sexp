(cast3-file
  (interface "OverflowCheckedNat"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OverflowCheckedNat" (exports "OverflowCheckedNat")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (assign (ident "a") (int-lit 100)) (send (ident "R") (ident "a"))))))))
