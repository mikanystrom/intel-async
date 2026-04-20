(cast3-file
  (interface "Base"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Derived"
    (import (ident "Base"))
    (reveal-partial (ident "T") (field-access (ident "Base") "T"))))
