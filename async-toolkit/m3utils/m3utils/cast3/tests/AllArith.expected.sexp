(cast3-file
  (interface "AllArith"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 32 (0 4294967295)))
        (port "B" - (integer #f #f 32 (0 4294967295)))
        (port "R" + (integer #f #f 32 (0 4294967295))))))
  (module "AllArith" (exports "AllArith")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 32 (0 4294967295))) (var-decl "b" (integer #f #f 32 (0 4294967295))) (var-decl "r" (integer #f #f 32 (0 4294967295))) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id r) (+ (id a) (id b))) (assign (id r) (- (id a) (id b))) (assign (id r) (* (id a) (id b))) (assign (id r) (/ (id a) (id b))) (assign (id r) (% (id a) (id b))) (assign (id r) (** (id a) 2)) (send (id R) (id r)))))))))))
