(cast3-file
  (interface "Flags"
    (type-def "mode" (enum-type "read" "write" "execute"))
    (type-def "perms" (set-type (named-type "mode")))
    (type-opaque "T" (process-type
        (port "In" - (named-type "perms"))
        (port "Out" + (bool-type))))))
