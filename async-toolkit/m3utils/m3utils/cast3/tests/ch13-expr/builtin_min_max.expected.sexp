(cast3-file
  (interface "BuiltinMinMax"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BuiltinMinMax" (exports "BuiltinMinMax")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id c) (integer #f #f 8 ()) none)) (sequence (assign (id a) 10) (assign (id b) 20) (assign (id c) (apply (id min) (id a) (id b))) (send (id R) (id c)))))))))
