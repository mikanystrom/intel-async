(cast3-file
  (generic-interface "Source" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Sink" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ())))))
  (module "BadWire" (exports "BadWire")
    (import (id Source))
    (import (id Sink))
    (reveal (id T) (process
      (subcells
        (chan-decl "c" (slack 1))
        (instance "src" (instantiated-type (inst-type (id Source) (actuals 8) "T") (actuals (id c))))
        (instance "snk" (instantiated-type (inst-type (id Sink) (actuals 8) "T") (actuals (id c)))))))))
