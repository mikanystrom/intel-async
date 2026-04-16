(cast3-file
  (interface "S08ImportAs"
    (import-as "Buffer" "B")
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))))
