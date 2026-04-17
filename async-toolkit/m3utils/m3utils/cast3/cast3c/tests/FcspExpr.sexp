(cast3-file
  (interface "FcspExpr"
    (type-opaque "T" (process-type)))
  (module "FcspExpr" (exports "FcspExpr")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (var-decl "y" (nat-sugar-type (int-lit 32))) (var-decl "z" (nat-sugar-type (int-lit 32))) (var-decl "t" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 10)) (assign (ident "y") (int-lit 20)) (assign (ident "t") (add (add (add (ident "x") (ident "y")) (ident "z")) (ident "t"))) (assign (ident "z") (mul (ident "x") (int-lit 2))) (assign (ident "y") (sub (add (ident "z") (ident "x")) (int-lit 3))) (print (ident "t")) (print (ident "y")) (print (ident "z"))))))))
