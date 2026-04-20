(cast3-file
  (module "BitsNatAssign" (exports "BitsNatAssign")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 42)) (assign (ident "b") (ident "a"))))))))))
