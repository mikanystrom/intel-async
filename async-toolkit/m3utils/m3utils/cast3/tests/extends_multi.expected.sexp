(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Chain3"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Chain3" (exports "Chain3")
    (import "Cell")
    (reveal "T" (process
      (subcells
        (chan-decl "c0" (channel-type (bits-type (int-lit 8))))
        (chan-decl "c1" (channel-type (bits-type (int-lit 8))))
        (instance "s0"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "L") (ident "c0")))
        (instance "s1"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "c0") (ident "c1")))
        (instance "s2"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "c1") (ident "R")))))))
  (module-extends "FastChain3" "Chain3"
    (replace "s0" (qualified-type "FastCell" "T"))
    (replace "s1" (qualified-type "FastCell" "T"))
    (replace "s2" (qualified-type "FastCell" "T"))))
