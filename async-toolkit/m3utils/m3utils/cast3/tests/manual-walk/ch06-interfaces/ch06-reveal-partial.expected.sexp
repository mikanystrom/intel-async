(cast3-file
  (interface "Base"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Derived"
    (import "Base")
    (reveal-partial "T" (qualified-type "Base" "T"))))
