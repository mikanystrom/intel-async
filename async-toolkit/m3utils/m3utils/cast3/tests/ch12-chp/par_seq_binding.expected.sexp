(cast3-file
  (interface "ParSeqBinding"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "ParSeqBinding" (exports "ParSeqBinding")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id r) (integer #f #f 8 ()) none)) (sequence (assign (id r) 0) (parallel (recv (id A) (id a)) (recv (id B) (id b))) (send (id R) (id a)))))))))
