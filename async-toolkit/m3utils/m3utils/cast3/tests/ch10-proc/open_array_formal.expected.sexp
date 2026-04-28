(cast3-file
  (interface "OpenArrayFormal"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "OpenArrayFormal" (exports "OpenArrayFormal")
    (func-def "sum"
      (formals (formal "a" - (open-array-type (nat-sugar-type (int-lit 8)))))
      (nat-sugar-type (int-lit 8))
      (chp-block (seq (var-decl "s" (nat-sugar-type (int-lit 8))) (seq (assign (ident "s") (array-access (ident "a") (int-lit 0))) (assign (ident "s") (add (ident "s") (array-access (ident "a") (int-lit 1))))))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "data" (array-type (subrange-type (int-lit 0) (int-lit 3)) (nat-sugar-type (int-lit 8)))) (var-decl "r" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (array-access (ident "data") (int-lit 0))) (assign (ident "r") (call "sum" (ident "data")))))))))))
