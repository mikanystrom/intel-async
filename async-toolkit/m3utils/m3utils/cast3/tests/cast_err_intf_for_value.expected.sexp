(cast3-file
  (generic-interface "Sized" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "D" - (integer #f #f (id W) ())))))
  (interface "Other"
    (type-def "X" (integer #f #f 8 (0 255))))
  (interface-inst "Bad" (instantiated-type (id Sized) (actuals (id Other)))
))
