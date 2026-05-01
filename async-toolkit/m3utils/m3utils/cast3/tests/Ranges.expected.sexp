(cast3-file
  (interface "Ranges"
    (type-def "narrow" (integer #f #f 7 (0 99)))
    (type-def "wide" (integer #f #f 8 (0 255)))
    (type-opaque "T" (process-type
        (port "In" - (id narrow))
        (port "Out" + (id wide))))))
