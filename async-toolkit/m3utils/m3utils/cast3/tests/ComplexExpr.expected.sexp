(cast3-file
  (interface "ComplexExpr"
    (type-opaque T (process-type
        (port A - (integer #f #f 32 ()))
        (port B - (integer #f #f 32 ()))
        (port R + (integer #f #f 32 ())))))
  (module "ComplexExpr" (exports "ComplexExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 32 ()) none)) (var1 (decl1 (id b) (integer #f #f 32 ()) none)) (var1 (decl1 (id r) (integer #f #f 32 ()) none)) (do
          (#t (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id r) (| (& (id a) 255) (^ (id b) 240))) (assign (id r) (+ (id a) (* (id b) 2))) (assign (id r) (| (not (& (id a) (id b))) (^ (id a) (id b)))) (assign (id r) (| (<< (id a) 8) (>> (id b) 24))) (assign (id r) (** (+ (id a) 1) 2)) (send (id R) (id r)))))))))))
