(cast3-file
  (interface "OpsShr"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "OpsShr" (exports "OpsShr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 ()) none)) (var1 (decl1 (id c) (integer #f #f 16 ()) none)) (sequence (assign (id a) 65280) (assign (id c) (>> (id a) 1)) (assign (id c) (>> (id a) 4)) (assign (id c) (>> (id a) 8)) (assign (id c) (>> 61440 12)) (send (id R) (id c)))))))))
