(cast3-file
  (interface "Doubler"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "DoublerSpec" (exports (id Doubler))
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id L) (id x)) (send (id R) (+ (id x) (id x)))))))))))
  (generic-interface "AddK" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (interface-inst "AddK80" (instantiated-type (id AddK) (actuals 8 0))
)
  (module "DoublerImpl" (exports (id Doubler))
    (import (id AddK80))
    (reveal (id T) (process
      (subcells
        (chan-decl "mid" (slack 1))
        (instance "s0" (instantiated-type (member-access (id AddK80) T) (actuals (id L) (id mid))))
        (instance "s1" (instantiated-type (member-access (id AddK80) T) (actuals (id mid) (id R)))))))))
