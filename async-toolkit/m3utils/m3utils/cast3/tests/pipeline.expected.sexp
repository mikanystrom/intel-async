(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Stage" (exports "Stage")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (do
          (sequence (recv (id L) (id x)) (send (id R) (+ (id x) (id K)))))))))))
  (interface "Pipeline"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "Pipeline" (exports "Pipeline")
    (import (id Stage))
    (reveal (id T) (process
      (subcells
        (chan-decl "mid" (slack 1))
        (instance "s0" (instantiated-type (inst-type (id Stage) (actuals 8 1) "T") (actuals (id L) (id mid))))
        (instance "s1" (instantiated-type (inst-type (id Stage) (actuals 8 0) "T") (actuals (id mid) (id R)))))))))
