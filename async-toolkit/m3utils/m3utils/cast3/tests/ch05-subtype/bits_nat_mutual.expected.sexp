(cast3-file
  (interface "BitsNatMutual"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "BitsNatMutual" (exports "BitsNatMutual")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (sequence (assign (id b) 42) (assign (id n) (id b)) (assign (id b) (id n)) (send (id R) (id n)))))))))
