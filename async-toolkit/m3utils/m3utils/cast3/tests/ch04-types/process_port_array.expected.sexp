(cast3-file
  (interface "ProcessPortArray"
    (type-opaque "Merge" (process-type
        (port "L" - (array-type (subrange-type (int-lit 0) (int-lit 3)) (port-type (nat-sugar-type (int-lit 8)))))
        (port "R" + (nat-sugar-type (int-lit 8)))))))
