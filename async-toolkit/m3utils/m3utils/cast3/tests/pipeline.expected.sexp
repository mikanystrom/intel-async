(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Stage" (exports "Stage")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (ident "K")))))))))))
  (interface "Pipeline"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Pipeline" (exports "Pipeline")
    (import (ident "Stage"))
    (reveal (ident "T") (process
      (subcells
        (instance "mid" (channel-type (bits-type (int-lit 8))))
        (instance "s0" (instantiated-type (inst-type (ident "Stage") (actuals (int-lit 8) (int-lit 1)) "T") (actuals (ident "L") (ident "mid"))))
        (instance "s1" (instantiated-type (inst-type (ident "Stage") (actuals (int-lit 8) (int-lit 0)) "T") (actuals (ident "mid") (ident "R")))))))))
