(cast3-file
  (interface "OpsShl"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "OpsShl" (exports "OpsShl")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 ()) none)) (var1 (decl1 (id c) (integer #f #f 16 ()) none)) (sequence (assign (id a) 1) (assign (id c) (<< (id a) 1)) (assign (id c) (<< (id a) 4)) (assign (id c) (<< (id a) 8)) (assign (id c) (<< 255 4)) (send (id R) (id c)))))))))
