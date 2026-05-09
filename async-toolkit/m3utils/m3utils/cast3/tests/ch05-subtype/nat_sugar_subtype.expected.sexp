(cast3-file
  (interface "NatSugarSubtype"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "NatSugarSubtype" (exports "NatSugarSubtype")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (sequence (assign (id a) 100) (assign (id b) (id a)) (assign (id a) (id b)) (send (id R) (id a)))))))))
