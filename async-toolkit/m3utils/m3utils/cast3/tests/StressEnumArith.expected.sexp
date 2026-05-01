(cast3-file
  (interface "StressEnumArith"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "StressEnumArith" (exports "StressEnumArith")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (assign (ident "c") (field-access (ident "color") "red")) (assign (ident "x") (add (ident "c") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
