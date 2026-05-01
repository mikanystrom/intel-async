(cast3-file
  (generic-interface "Node" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Node" (exports "Node")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (sequence (recv (id L) (id x)) (send (id R) (+ (id x) 1))))))))))
  (interface "Ring"
    (type-opaque "T" (process-type)))
  (module "Ring" (exports "Ring")
    (import (id Node))
    (const-def "N" 4)
    (const-def "W" 8)
    (reveal (id T) (process
      (subcells
        (chan-array-decl "c" "i" (slack 1))
        (elab-loop "i" (range 0 (- (id N) 1))
        (instance "p" "i" (instantiated-type (inst-type (id Node) (actuals (id W)) "T") (actuals (array-access (id c) (id i)) (array-access (id c) (% (+ (id i) 1) (id N))))))))))))
