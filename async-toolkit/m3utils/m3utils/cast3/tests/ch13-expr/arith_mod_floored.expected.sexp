(cast3-file
  (interface "ArithModFloored"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "ArithModFloored" (exports "ArithModFloored")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (integer #f #f 16 ()) none)) (sequence (assign (id r) (floored-mod 7 2)) (send (id R) (id r)))))))))
