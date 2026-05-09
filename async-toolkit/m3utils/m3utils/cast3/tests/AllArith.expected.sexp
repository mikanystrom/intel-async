(cast3-file
  (interface "AllArith"
    (type-opaque T (process-type
        (port A - (integer #f #f 32 (0 4294967295)))
        (port B - (integer #f #f 32 (0 4294967295)))
        (port R + (integer #f #f 32 (0 4294967295))))))
  (module "AllArith" (exports "AllArith")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id b) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id r) (integer #f #f 32 (0 4294967295)) none)) (do
          (#t (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id r) (+ (id a) (id b))) (assign (id r) (- (id a) (id b))) (assign (id r) (* (id a) (id b))) (assign (id r) (/ (id a) (id b))) (assign (id r) (% (id a) (id b))) (assign (id r) (** (id a) 2)) (send (id R) (id r)))))))))))
