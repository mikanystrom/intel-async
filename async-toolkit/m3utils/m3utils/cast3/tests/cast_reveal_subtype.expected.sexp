(cast3-file
  (interface "Readable"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "BiDir"
    (import "Readable")
    (type-opaque "T" (process-type
        (port "ReadPort" + (nat-sugar-type (int-lit 8)))
        (port "WritePort" - (nat-sugar-type (int-lit 8)))))
    (reveal-partial "T" (qualified-type "Readable" "T")
      (port-map ("R" "ReadPort")))))
