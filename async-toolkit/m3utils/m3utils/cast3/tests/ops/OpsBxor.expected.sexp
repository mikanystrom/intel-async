(cast3-file
  (interface "OpsBxor"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "OpsBxor" (exports "OpsBxor")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 ()) none)) (var1 (decl1 (id b) (integer #f #f 16 ()) none)) (var1 (decl1 (id c) (integer #f #f 16 ()) none)) (sequence (assign (id a) 255) (assign (id b) 170) (assign (id c) (^ (id a) (id b))) (assign (id c) (^ (id a) (id a))) (assign (id c) (^ (id a) 0)) (assign (id c) (^ 65535 (id a))) (send (id R) (id c)))))))))
