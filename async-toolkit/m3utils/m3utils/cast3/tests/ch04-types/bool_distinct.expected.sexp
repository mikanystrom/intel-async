(cast3-file
  (interface "BoolDistinct"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "BoolDistinct" (exports "BoolDistinct")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id flag) (boolean #f) none)) (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (sequence (assign (id flag) #t) (assign (id n) (apply (id b2i) (id flag))) (assign (id flag) (apply (id i2b) (id n))) (send (id R) (id flag)))))))))
