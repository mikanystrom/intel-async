(cast3-file
  (generic-interface "Wrapper" (params (param-interface "I"))
    (type-opaque "T" (process-type
        (port "D" - (member-access (id I) data)))))
  (interface-inst "Bad" (instantiated-type (id Wrapper) (actuals 42))
))
