(cast3-file
  (interface "SetEmpty"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_set" (set-type (named-type "color")))))
