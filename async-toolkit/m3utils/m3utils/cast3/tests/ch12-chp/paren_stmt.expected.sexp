(cast3-file
  (interface "ParenStmt"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ()))
        (port S + (integer #f #f 8 ())))))
  (module "ParenStmt" (exports "ParenStmt")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (parallel (sequence (recv (id A) (id a)) (send (id R) (id a))) (sequence (recv (id B) (id b)) (send (id S) (id b))))))))))
