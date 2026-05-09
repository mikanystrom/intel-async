(cast3-file
  (interface "OpsBand"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "OpsBand" (exports "OpsBand")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 ()) none)) (var1 (decl1 (id b) (integer #f #f 16 ()) none)) (var1 (decl1 (id c) (integer #f #f 16 ()) none)) (sequence (assign (id a) 255) (assign (id b) 15) (assign (id c) (& (id a) (id b))) (assign (id c) (& (id a) 0)) (assign (id c) (& (id a) 65535)) (assign (id c) (& 170 85)) (send (id R) (id c)))))))))
