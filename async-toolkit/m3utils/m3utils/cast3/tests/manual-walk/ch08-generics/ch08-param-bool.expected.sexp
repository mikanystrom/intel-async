(cast3-file
  (generic-interface "ParamBool" (params (param-bool "EN"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
