(cast3-file
  (interface "CondExpr"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "CondExpr" (exports "CondExpr")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (cond-expr (gt (ident "x") (int-lit 10)) (ident "x") (int-lit 0))))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (cond-expr (gt (ident "x") (int-lit 10)) (ident "x") (int-lit 0))))))))))))
>>>>>>> origin/csp-decomposition
