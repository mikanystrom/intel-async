(cast3-file
  (interface "CondExprRT"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "CondExprRT" (exports "CondExprRT")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (assign (ident "x") (cond-expr (gt (int-lit 3) (int-lit 2)) (int-lit 42) (int-lit 0))) (print (ident "x")) (assign (ident "x") (cond-expr (gt (int-lit 1) (int-lit 5)) (int-lit 99) (int-lit 7))) (print (ident "x"))))))))))
