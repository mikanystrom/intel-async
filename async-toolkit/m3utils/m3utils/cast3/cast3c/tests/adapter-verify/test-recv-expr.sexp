(cast3-file
  (interface "TestRecvExpr"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TestRecvExpr" (exports "TestRecvExpr")
    (reveal "T" (process
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (loop
          (send (ident "R") (recv-expression (ident "L")))))))))
