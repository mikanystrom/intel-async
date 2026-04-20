(cast3-file
  (interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "TwoStage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "TwoStage" (exports "TwoStage")
    (import (ident "Stage"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (ident "W"))))
        (new-instance "s0"
          (inst-type (ident "Stage") (actuals (ident "W") (int-lit 1)) "T")
          (bindings (ident "L") (ident "mid")))
        (new-instance "s1"
          (inst-type (ident "Stage") (actuals (ident "W") (int-lit 0)) "T")
          (bindings (ident "mid") (ident "R")))))))
  (derived-interface "TwoStage8" (instantiated-type (ident "TwoStage") (actuals (int-lit 8)))
)
  (derived-interface "TwoStage16" (instantiated-type (ident "TwoStage") (actuals (int-lit 16)))
))
