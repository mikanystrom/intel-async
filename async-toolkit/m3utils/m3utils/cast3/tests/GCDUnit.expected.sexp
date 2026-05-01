(cast3-file
  (generic-interface "GCDUnit" (params (param-nat "W"))
    (type-def "pair" (record-type
        (field "a" (integer #f #f (id W) ()))
        (field "b" (integer #f #f (id W) ()))))
    (type-opaque "T" (process-type
        (port "In" - (id pair))
        (port "Result" + (integer #f #f (id W) ())))))
  (module "GCDUnit" (exports "GCDUnit")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "p" (id pair)) (var-decl "a" (integer #f #f (id W) ())) (var-decl "b" (integer #f #f (id W) ())) (sequence (recv (id In) (id p)) (assign (id a) (member-access (id p) a)) (assign (id b) (member-access (id p) b)) (do
          (nondet-if
                (guard (!= (id a) (id b))
                  (nondet-if
                (guard (> (id a) (id b))
                  (assign (id a) (- (id a) (id b))))
                (guard (> (id b) (id a))
                  (assign (id b) (- (id b) (id a)))))))) (send (id Result) (id a))))))))))
  (generic-interface "DualGCD" (params (param-nat "W"))
    (type-def "pair" (record-type
        (field "a" (integer #f #f (id W) ()))
        (field "b" (integer #f #f (id W) ()))))
    (type-opaque "T" (process-type
        (port "In0" - (id pair))
        (port "In1" - (id pair))
        (port "Result" + (integer #f #f (id W) ())))))
  (module "DualGCD" (exports "DualGCD")
    (import (id GCDUnit))
    (reveal (id T) (process
      (subcells
        (chan-decl "r0" (slack 1))
        (chan-decl "r1" (slack 1))
        (instance "g0" (instantiated-type (inst-type (id GCDUnit) (actuals (id W)) "T") (actuals (id In0) (id r0))))
        (instance "g1" (instantiated-type (inst-type (id GCDUnit) (actuals (id W)) "T") (actuals (id In1) (id r1)))))       (chp
        (do
          (nondet-if
                (guard (probe (id r0))
                  (chp-block (sequence (var-decl "v" (integer #f #f (id W) ())) (sequence (recv (id r0) (id v)) (send (id Result) (id v))))))
                (guard (probe (id r1))
                  (chp-block (sequence (var-decl "v" (integer #f #f (id W) ())) (sequence (recv (id r1) (id v)) (send (id Result) (id v)))))))))))))
