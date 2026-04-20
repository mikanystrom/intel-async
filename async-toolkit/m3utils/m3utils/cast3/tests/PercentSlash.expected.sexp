(cast3-file
  (interface "PercentSlash"
    (const-def "HALF" (div (int-lit 100) (int-lit 2)))
    (const-def "REM" (mod (int-lit 100) (int-lit 7)))
    (const-def "BIG" (div (exp (int-lit 2) (int-lit 64)) (int-lit 3)))
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 16)))
        (port "Q" + (nat-sugar-type (int-lit 16)))
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "PercentSlash" (exports "PercentSlash")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "q" (nat-sugar-type (int-lit 16))) (var-decl "r" (nat-sugar-type (int-lit 16))) (loop
          (seq (recv (ident "A") (ident "a")) (assign (ident "q") (div (ident "a") (int-lit 7))) (assign (ident "r") (mod (ident "a") (int-lit 7))) (send (ident "Q") (ident "q")) (send (ident "R") (ident "r")))))))))))
