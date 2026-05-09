(cast3-file
  (interface "DefaultInitAll"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "DefaultInitAll" (exports "DefaultInitAll")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id s) (integer #f #t 8 ()) none)) (var1 (decl1 (id flag) (boolean #f) none)) (var1 (decl1 (id c) (id color) none)) (sequence (send (id R) (id n)) (send (id R) (id b)) (send (id R) (id s)) (send (id R) (apply (id b2i) (id flag))) (send (id R) (apply (id ord) (id c))))))))))
