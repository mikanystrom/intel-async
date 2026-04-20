(cast3-file
  (interface "Buffer" (params (param-nat "N"))
    (type-def "data" (bits-type (ident "N"))))
  (derived-interface "Buffer32" (instantiated-type (ident "Buffer") (actuals (int-lit 32)))
)
  (module "Main" (exports (ident "Main") (ident "Buffer32"))
))
