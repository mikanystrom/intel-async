(cast3-file
  (interface "Readable"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "BiDir"
    (import (ident "Readable"))
    (type-opaque "T" (process-type
        (port "ReadPort" + (nat-sugar-type (int-lit 8)))
        (port "WritePort" - (nat-sugar-type (int-lit 8)))))
    (reveal-partial (ident "T") (instantiated-type (field-access (ident "Readable") "T") (actuals (port-map "R" (ident "ReadPort")))))))
