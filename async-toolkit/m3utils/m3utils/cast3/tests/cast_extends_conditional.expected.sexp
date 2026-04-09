(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Pipe"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Pipe" (exports "Pipe")
    (import "Cell")
    (reveal "T" (process
      (subcells
        (chan-decl "mid" (channel-type (bits-type (int-lit 8))))
        (instance "s0"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "L") (ident "mid")))
        (instance "s1"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (ident "mid") (ident "R")))))))
  (module-extends "OptPipe" "Pipe"
    (elab-if (bool-lit true)     (replace "s0" (qualified-type "FastCell" "T")))))
