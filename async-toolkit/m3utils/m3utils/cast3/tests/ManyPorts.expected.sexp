(cast3-file
  (interface "ManyPorts"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "header" (record-type
        (field "src" (integer #f #f 8 ()))
        (field "dst" (integer #f #f 8 ()))))
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 16 ()))
        (port "C" - (boolean #f))
        (port "D" - (id header))
        (port "E" - (id color))
        (port "R" + (integer #f #f 32 (0 4294967295)))))))
