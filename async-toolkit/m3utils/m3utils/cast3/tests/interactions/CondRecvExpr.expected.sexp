(cast3-file
  (interface "CondRecvExpr"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "CondRecvExpr" (exports "CondRecvExpr")
    (reveal (id T) (process
      (chp
        (do
          (#t (send (id R) (cond-expr (probe (id L)) (recv-expression (id L)) 0)))))))))
