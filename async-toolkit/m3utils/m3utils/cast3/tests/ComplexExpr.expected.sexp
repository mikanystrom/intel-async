(cast3-file
  (interface "ComplexExpr"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 32 ()))
        (port "B" - (integer #f #f 32 ()))
        (port "R" + (integer #f #f 32 ())))))
  (module "ComplexExpr" (exports "ComplexExpr")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 32 ())) (var-decl "b" (integer #f #f 32 ())) (var-decl "r" (integer #f #f 32 ())) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id r) (| (& (id a) 255) (^ (id b) 240))) (assign (id r) (+ (id a) (* (id b) 2))) (assign (id r) (| (not (& (id a) (id b))) (^ (id a) (id b)))) (assign (id r) (| (<< (id a) 8) (>> (id b) 24))) (assign (id r) (** (+ (id a) 1) 2)) (send (id R) (id r)))))))))))
