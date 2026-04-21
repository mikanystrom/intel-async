(cast3-file
  (interface "Flags"
    (type-def "mode" (enum-type "read" "write" "execute"))
    (type-def "perms" (set-type (ident "mode")))
    (type-opaque "T" (process-type
        (port "In" - (ident "perms"))
        (port "Out" + (bool-type))))))
