(cast3-file
  (interface "Lib"
    (const-def "A" (int-lit 1))
    (const-def "B" (int-lit 2)))
  (interface "User"
    (from-import "Lib" "A")
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
