(cast3-file
  (interface "StressEnumArith"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "StressEnumArith" (exports "StressEnumArith")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (assign (ident "c") (ident "red")) (assign (ident "x") (add (ident "c") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
