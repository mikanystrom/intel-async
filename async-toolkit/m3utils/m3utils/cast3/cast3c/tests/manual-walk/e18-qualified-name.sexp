(cast3-file
  (interface "E18QualifiedName"
    (import "Buffer")
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))))
