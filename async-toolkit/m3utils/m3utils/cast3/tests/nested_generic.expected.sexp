(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "TwoStage" (params (param-nat "W"))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "TwoStage" (params (param-nat "W")) (exports "TwoStage")
    (import "Stage")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (ident "W"))))
        (instance "s0"
          (qualified-type "Stage" "T")
          (actuals (ident "W") (int-lit 1))
          (bindings (ident "L") (ident "mid")))
        (instance "s1"
          (qualified-type "Stage" "T")
          (actuals (ident "W") (int-lit 0))
          (bindings (ident "mid") (ident "R")))))))
  (interface-inst "TwoStage8" "TwoStage" (actuals (int-lit 8)))
  (interface-inst "TwoStage16" "TwoStage" (actuals (int-lit 16))))
