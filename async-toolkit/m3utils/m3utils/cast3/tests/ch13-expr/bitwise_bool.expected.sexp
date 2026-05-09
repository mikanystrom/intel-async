(cast3-file
  (interface "BitwiseBool"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BitwiseBool" (exports "BitwiseBool")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id b) (boolean #f) none)) (sequence (assign (id a) #t) (assign (id b) #f) (send (id R) (+ (+ (+ (apply (id b2i) (& (id a) (id b))) (* (apply (id b2i) (| (id a) (id b))) 2)) (* (apply (id b2i) (^ (id a) (id b))) 4)) (* (apply (id b2i) (not (id a))) 8))))))))))
