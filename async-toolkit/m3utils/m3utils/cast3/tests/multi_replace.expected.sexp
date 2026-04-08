(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Chain"
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Chain" (exports "Chain")
    (import "Cell")
    (reveal "T" (process
      (subcells
        (chan-decl "c0" (channel-type (bits-type (int-lit 8))))
        (chan-decl "c1" (channel-type (bits-type (int-lit 8))))
        (instance "a"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "L") (ident "c0")))
        (instance "b"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "c0") (ident "c1")))
        (instance "c"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "c1") (ident "R")))))))
  (module-extends "FastChain" "Chain"
    (replace "a" (qualified-type "FastCell" "T"))
    (replace "b" (qualified-type "FastCell" "T"))
    (replace "c" (qualified-type "FastCell" "T"))))
