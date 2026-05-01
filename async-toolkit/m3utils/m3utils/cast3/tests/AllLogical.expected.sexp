(cast3-file
  (interface "AllLogical"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 16 ()))
        (port "B" - (integer #f #f 16 ()))
        (port "R" + (integer #f #f 16 ())))))
  (module "AllLogical" (exports "AllLogical")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 16 ())) (var-decl "b" (integer #f #f 16 ())) (var-decl "r" (integer #f #f 16 ())) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id r) (& (id a) (id b))) (assign (id r) (| (id a) (id b))) (assign (id r) (^ (id a) (id b))) (assign (id r) (not (id a))) (assign (id r) (<< (id a) 4)) (assign (id r) (>> (id a) 4)) (send (id R) (id r)))))))))))
