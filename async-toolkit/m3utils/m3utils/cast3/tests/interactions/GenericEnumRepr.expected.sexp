(cast3-file
  (generic-interface "GenericEnumRepr" (params (param-nat W))
    (type-def color (enum-type red green blue))
    (type-def color_enc (represents-type (id color) (encoding-named onehot)))
    (type-opaque T (process-type
        (port L - (id color_enc))
        (port R + (id color_enc))))))
