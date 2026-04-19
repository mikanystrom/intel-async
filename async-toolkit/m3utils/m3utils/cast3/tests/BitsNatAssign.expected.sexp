(cast3-file
  (module "BitsNatAssign" (exports "BitsNatAssign")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (assign (ident "a") (int-lit 42)) (assign (ident "b") (ident "a"))))))))
