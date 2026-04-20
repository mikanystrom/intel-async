(cast3-file
  (interface "SemiCommaPrec"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "X" + (nat-sugar-type (int-lit 8)))
        (port "Y" + (nat-sugar-type (int-lit 8))))))
  (module "SemiCommaPrec" (exports "SemiCommaPrec")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (seq (recv (ident "A") (ident "a")) (par (send (ident "X") (ident "a")) (send (ident "Y") (ident "a"))) (recv (ident "B") (ident "b"))))))))))
