(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "TwoStage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "TwoStage" (exports "TwoStage")
    (import (id Stage))
    (reveal (id T) (process
      (subcells
        (chan-decl "mid" (slack 1))
        (instance "s0" (instantiated-type (inst-type (id Stage) (actuals (id W) 1) "T") (actuals (id L) (id mid))))
        (instance "s1" (instantiated-type (inst-type (id Stage) (actuals (id W) 0) "T") (actuals (id mid) (id R))))))))
  (interface-inst "TwoStage8" (instantiated-type (id TwoStage) (actuals 8))
)
  (interface-inst "TwoStage16" (instantiated-type (id TwoStage) (actuals 16))
))
