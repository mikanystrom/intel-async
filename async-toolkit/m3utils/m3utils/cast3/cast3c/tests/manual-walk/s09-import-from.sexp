(cast3-file
  (interface "S09ImportFrom"
    (from-import "Buffer" "T")
    (type-opaque "S" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))))
