(cast3-file
  (interface "Readable"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (interface "BiDir"
    (import (id Readable))
    (type-opaque "T" (process-type
        (port "ReadPort" + (integer #f #f 8 (0 255)))
        (port "WritePort" - (integer #f #f 8 (0 255)))))
    (reveal-partial (id T) (instantiated-type (member-access (id Readable) T) (actuals (port-map "R" (id ReadPort)))))))
