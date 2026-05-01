(cast3-file
  (interface "BitsNatArith"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 ()))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 ())))))
  (module "BitsNatArith" (exports "BitsNatArith")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 ())) (var-decl "b" (integer #f #f 8 (0 255))) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (send (id R) (+ (id a) (id b)))))))))))
