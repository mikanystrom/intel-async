(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Ring" (params (param-nat "N"))
    (type-opaque "T" (process-type)))
  (module "Ring" (exports "Ring")
    (import (id Cell))
    (reveal (id T) (process
      (subcells
        (elab-loop "i" (range 0 (- (id N) 1))
        (instance "c" "i" (channel-type (integer #f #f 8 ()))))
        (elab-loop "i" (range 0 (- (id N) 1))
        (instance "p" "i" (instantiated-type (inst-type (id Cell) (actuals 8) "T") (actuals (array-access (id c) (id i)) (array-access (id c) (% (+ (id i) 1) (id N)))))))
        (elab-if (== (id N) 0)         (chan-decl "dummy" (slack 1))))))))
