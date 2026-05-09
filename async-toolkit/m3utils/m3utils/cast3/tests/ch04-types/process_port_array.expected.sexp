(cast3-file
  (interface "ProcessPortArray"
    (type-opaque Merge (process-type
        (port L - (array-type (subrange-type 0 3) (port-type (integer #f #f 8 (0 255)))))
        (port R + (integer #f #f 8 (0 255)))))))
