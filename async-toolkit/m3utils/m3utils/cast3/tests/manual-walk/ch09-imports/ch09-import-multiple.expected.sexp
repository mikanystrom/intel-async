(cast3-file
  (interface "A"
    (const-def "X" (int-lit 1)))
  (interface "B"
    (const-def "Y" (int-lit 2)))
  (interface "User"
    (import "A")
    (import "B")
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
