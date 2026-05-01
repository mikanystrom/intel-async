(cast3-file
  (generic-interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (generic-interface "Wrapper" (params (param-nat "W") (param-bool "UseFast"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Wrapper" (exports "Wrapper")
    (import (id Buf))
    (reveal (id T) (process
      (subcells
        (elab-if (== (id UseFast) #t)         (instance "b" (instantiated-type (inst-type (id FastBuf) (actuals (id W)) "T") (actuals (id L) (id R)))))
        (elab-if (== (id UseFast) #f)         (instance "b" (instantiated-type (inst-type (id Buf) (actuals (id W)) "T") (actuals (id L) (id R))))))))))
