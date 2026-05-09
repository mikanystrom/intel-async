(cast3-file
  (generic-interface "ParamIntf" (params (param-interface Types))
    (type-opaque T (process-type
        (port L - (member-access (id Types) T))
        (port R + (member-access (id Types) T))))))
