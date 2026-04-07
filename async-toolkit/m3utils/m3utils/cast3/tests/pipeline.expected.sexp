(cast3-file
  (generic-interface "Stage" (params (param-nat "W") (param-nat "K"))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Stage" (params (param-nat "W") (param-nat "K")) (exports "Stage")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "x" (bits-type (ident "W")))
          (loop
            (seq
              (recv (ident "L") (ident "x"))
              (send (ident "R") (add (ident "x") (ident "K"))))))))))
  (interface "Pipeline"
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Pipeline" (exports "Pipeline")
    (import "Stage")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (int-lit 8))))
        (instance "s0"
          (qualified-type "Stage" "T")
          (actuals (int-lit 8) (int-lit 1))
          (bindings (ident "L") (ident "mid")))
        (instance "s1"
          (qualified-type "Stage" "T")
          (actuals (int-lit 8) (int-lit 0))
          (bindings (ident "mid") (ident "R"))))))))
