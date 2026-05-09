(cast3-file
  (interface "FixedWidthTypes"
    (type-def byte (integer #f #f 8 ()))
    (type-def flag (boolean #f))
    (type-def state (enum-type idle run done))
    (type-def header (record-type
        (field "tag" (integer #f #f 4 ()))
        (field "data" (integer #f #f 12 ()))))
    (type-opaque T (process-type
        (port A - (id byte))
        (port B - (id flag))
        (port C - (id state))
        (port D - (id header))
        (port R + (integer #f #f 16 ()))))))
