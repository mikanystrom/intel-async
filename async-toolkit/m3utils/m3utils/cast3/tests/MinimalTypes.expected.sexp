(cast3-file
  (interface "MinimalTypes"
    (type-def single_val (integer #f #f 0 (0 0)))
    (type-def one_bit (integer #f #f 1 ()))
    (type-opaque T (process-type
        (port N - (integer #f #f 0 (0 0)))
        (port B - (integer #f #f 1 ()))
        (port R + (boolean #f)))))
  (module "MinimalTypes" (exports "MinimalTypes")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 0 (0 0)) none)) (var1 (decl1 (id b) (integer #f #f 1 ()) none)) (sequence (recv (id N) (id n)) (recv (id B) (id b)) (send (id R) (== (id n) 0)))))))))
