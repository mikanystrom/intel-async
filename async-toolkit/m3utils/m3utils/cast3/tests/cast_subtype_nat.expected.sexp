(cast3-file
  (interface "Ranges"
    (type-def "narrow" (nat-type (int-lit 0) (int-lit 99)))
    (type-def "wide" (nat-type (int-lit 0) (int-lit 255)))
    (type-opaque "T" (process-type
        (port "In" - (named-type "narrow"))
        (port "Out" + (named-type "wide"))))))
