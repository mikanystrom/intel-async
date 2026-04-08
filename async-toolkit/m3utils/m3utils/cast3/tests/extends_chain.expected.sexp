(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Base"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Base" (exports "Base")
    (import "Cell")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (int-lit 8))))
        (instance "a"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "L") (ident "mid")))
        (instance "b"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "mid") (ident "R")))))))
  (module-extends "Level1" "Base"
    (replace "a" (qualified-type "FastCell" "T")))
  (module-extends "Level2" "Level1"
    (replace "b" (qualified-type "FastCell" "T"))))
