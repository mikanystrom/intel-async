(cast3-file
  (interface "Flags"
    (type-def "mode" (enum-type "read" "write" "execute"))
    (type-def "perms" (set-type (id mode)))
    (type-opaque "T" (process-type
        (port "In" - (id perms))
        (port "Out" + (boolean #f))))))
