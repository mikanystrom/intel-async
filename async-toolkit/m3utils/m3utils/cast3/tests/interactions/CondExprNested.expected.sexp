(cast3-file
  (interface "CondExprNested"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "CondExprNested" (exports "CondExprNested")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (cond-expr (lt (ident "x") (int-lit 10)) (int-lit 0) (cond-expr (lt (ident "x") (int-lit 100)) (int-lit 1) (int-lit 2)))))))))))))
