(cast3-file
  (generic-interface "Buffer" (params (param-nat "N"))
    (type-def "data" (bits-type (ident "N"))))
  (interface-inst "Buffer32" "Buffer" (actuals (int-lit 32)))
  (module "Main" (exports "Main" "Buffer32")
    (import "Buffer32")))
