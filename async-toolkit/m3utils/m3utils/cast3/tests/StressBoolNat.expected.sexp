(cast3-file
  (interface "StressBoolNat"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "StressBoolNat" (exports "StressBoolNat")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (boolean #f) none)) (sequence (assign (id b) #t) (assign (id x) (id b)) (send (id R) (id x)))))))))
