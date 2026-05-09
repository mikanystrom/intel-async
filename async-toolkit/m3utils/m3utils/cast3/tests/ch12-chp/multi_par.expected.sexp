(cast3-file
  (interface "MultiPar"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 ()))
        (port C - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "MultiPar" (exports "MultiPar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id c) (integer #f #f 8 ()) none)) (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b)) (recv (id C) (id c))) (send (id R) (id a)))))))))
