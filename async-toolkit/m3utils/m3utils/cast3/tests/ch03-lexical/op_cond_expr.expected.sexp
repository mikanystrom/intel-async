(cast3-file
  (interface "OpCondExpr"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OpCondExpr" (exports "OpCondExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (cond-expr (gt (ident "x") (int-lit 100)) (int-lit 100) (ident "x")))))))))))
