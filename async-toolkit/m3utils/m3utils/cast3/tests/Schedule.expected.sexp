(cast3-file
  (generic-interface "Schedule" (params (param-nat "N") (param-nat "W"))
    (type-def "word" (integer #f #f (id W) ()))
    (type-def "table" (array-type (subrange-type 0 (- (id N) 1)) (id word)))
    (const-def "SIZE" (id N))
    (type-opaque "T" (process-type
        (port "In" - (id table))
        (port "Out" + (id word))))))
