(cast3-file
  (interface "RecvExprArith"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "RecvExprArith" (exports "RecvExprArith")
    (reveal (id T) (process
      (chp
        (do
          (#t (send (id R) (+ (recv-expression (id A)) (recv-expression (id B)))))))))))
