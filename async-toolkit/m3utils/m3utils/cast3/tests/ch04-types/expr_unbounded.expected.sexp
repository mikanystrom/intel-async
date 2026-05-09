(cast3-file
  (interface "ExprUnbounded"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ExprUnbounded" (exports "ExprUnbounded")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (sequence (assign (id b) (+ 200 100)) (send (id R) (id b)))))))))
