(cast3-file
  (interface "AssignCrossInt"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "AssignCrossInt" (exports "AssignCrossInt")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id s) (integer #f #t 8 ()) none)) (sequence (assign (id n) 42) (assign (id b) (id n)) (assign (id s) (id b)) (send (id R) (id s)))))))))
