(cast3-file
  (generic-interface "Merge" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f (id W) ()))
        (port "B" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Merge" (exports "Merge")
    (reveal (id T) (process
      (chp
        (do
          (nondet-if
                (guard (probe (id A))
                  (chp-block (sequence (var-decl "a" (integer #f #f (id W) ())) (sequence (recv (id A) (id a)) (send (id R) (id a))))))
                (guard (probe (id B))
                  (chp-block (sequence (var-decl "b" (integer #f #f (id W) ())) (sequence (recv (id B) (id b)) (send (id R) (id b))))))))))))
  (interface "Merge4x8"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 ()))
        (port "B" - (integer #f #f 8 ()))
        (port "C" - (integer #f #f 8 ()))
        (port "D" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "Merge4x8" (exports "Merge4x8")
    (import (id Merge))
    (reveal (id T) (process
      (subcells
        (chan-decl "x" (slack 1))
        (chan-decl "y" (slack 1))
        (instance "m0" (instantiated-type (inst-type (id Merge) (actuals 8) "T") (actuals (id A) (id B) (id x))))
        (instance "m1" (instantiated-type (inst-type (id Merge) (actuals 8) "T") (actuals (id C) (id D) (id y))))
        (instance "top" (instantiated-type (inst-type (id Merge) (actuals 8) "T") (actuals (id x) (id y) (id R)))))))))
