(cast3-file
  (interface "OpsPow"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "OpsPow" (exports "OpsPow")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (nat-sugar-type (int-lit 32))) (var-decl "b" (nat-sugar-type (int-lit 32))) (var-decl "c" (nat-sugar-type (int-lit 32))) (assign (ident "a") (int-lit 2)) (assign (ident "b") (int-lit 8)) (assign (ident "c") (exp (ident "a") (ident "b"))) (assign (ident "c") (exp (int-lit 2) (int-lit 16))) (assign (ident "c") (exp (int-lit 3) (int-lit 4))) (assign (ident "c") (exp (int-lit 2) (exp (int-lit 2) (int-lit 3)))) (send (ident "R") (ident "c"))))))))
