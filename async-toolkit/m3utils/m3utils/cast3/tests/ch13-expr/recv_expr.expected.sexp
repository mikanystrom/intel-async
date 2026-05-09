(cast3-file
  (interface "RecvExpr"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "RecvExpr" (exports "RecvExpr")
    (reveal (id T) (process
      (chp
        (do
          (#t (send (id R) (recv-expression (id L))))))))))
