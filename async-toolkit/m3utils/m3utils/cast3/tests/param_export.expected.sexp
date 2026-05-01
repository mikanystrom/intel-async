(cast3-file
  (generic-interface "Buffer" (params (param-nat "N"))
    (type-def "data" (integer #f #f (id N) ())))
  (interface-inst "Buffer32" (instantiated-type (id Buffer) (actuals 32))
)
  (module "Main" (exports (id Main) (id Buffer32))
))
