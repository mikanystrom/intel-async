(cast3-file
  (interface "CondRecvExpr"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "CondRecvExpr" (exports "CondRecvExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (loop
          (send (ident "R") (cond-expr (probe (ident "L")) (recv-expression (ident "L")) (int-lit 0))))))))))
