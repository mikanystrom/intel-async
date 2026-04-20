(cast3-file
  (interface "RecvExpr"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RecvExpr" (exports "RecvExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (loop
          (send (ident "R") (recv-expression (ident "L"))))))))))
