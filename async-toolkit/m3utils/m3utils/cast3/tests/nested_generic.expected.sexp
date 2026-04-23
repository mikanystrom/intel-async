(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "TwoStage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "TwoStage" (exports "TwoStage")
    (import (ident "Stage"))
    (reveal (ident "T") (process
      (subcells
        (instance "mid" (channel-type (bits-type (ident "W"))))
        (instance "s0" (instantiated-type (inst-type (ident "Stage") (actuals (ident "W") (int-lit 1)) "T") (actuals (ident "L") (ident "mid"))))
        (instance "s1" (instantiated-type (inst-type (ident "Stage") (actuals (ident "W") (int-lit 0)) "T") (actuals (ident "mid") (ident "R"))))))))
  (interface-inst "TwoStage8" (instantiated-type (ident "TwoStage") (actuals (int-lit 8)))
)
  (interface-inst "TwoStage16" (instantiated-type (ident "TwoStage") (actuals (int-lit 16)))
))
