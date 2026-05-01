(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Cell" (exports "Cell")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (do
          (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
  (interface "Chain"
    (const-def "N" 4)
    (const-def "W" 8)
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "Cell8" (instantiated-type (id Cell) (actuals 8))
)
  (module "Chain" (exports "Chain")
    (import (id Cell8))
    (reveal (id T) (process
      (subcells
        (chan-decl "c0" (slack 1))
        (chan-decl "c1" (slack 1))
        (chan-decl "c2" (slack 1))
        (instance "s0" (instantiated-type (member-access (id Cell8) T) (actuals (id L) (id c0))))
        (instance "s1" (instantiated-type (member-access (id Cell8) T) (actuals (id c0) (id c1))))
        (instance "s2" (instantiated-type (member-access (id Cell8) T) (actuals (id c1) (id c2))))
        (instance "s3" (instantiated-type (member-access (id Cell8) T) (actuals (id c2) (id R)))))))))
