(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "TwoStage" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "TwoStage" (params (param-nat "W")) (exports "TwoStage")
    (import "Stage")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (ident "W"))))
        (new-instance "s0"
          (inst-type "Stage" (actuals (ident "W") (int-lit 1)) "T")
          (bindings (ident "L") (ident "mid")))
        (new-instance "s1"
          (inst-type "Stage" (actuals (ident "W") (int-lit 0)) "T")
          (bindings (ident "mid") (ident "R")))))))
  (interface-inst "TwoStage8" "TwoStage" (actuals (int-lit 8)))
  (interface-inst "TwoStage16" "TwoStage" (actuals (int-lit 16))))
