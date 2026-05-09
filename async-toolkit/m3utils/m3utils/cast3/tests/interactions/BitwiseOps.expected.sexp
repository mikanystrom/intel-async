(cast3-file
  (interface "BitwiseOps"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BitwiseOps" (exports "BitwiseOps")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (assign (id a) 170) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (assign (id b) 85) (sequence (send (id R) (& (id a) (id b))) (send (id R) (| (id a) (id b))) (send (id R) (^ (id a) (id b))) (send (id R) (not (id a))))))))))
