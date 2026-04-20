(cast3-file
  (interface "ProcessSubcellsOnly"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessSubcellsOnly" (exports "ProcessSubcellsOnly")
    (import (ident "ProcessChpOnly"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (chan-decl "s0" (instantiated-type (field-access (ident "ProcessChpOnly") "T") (actuals (ident "L") (ident "c"))))
        (chan-decl "s1" (instantiated-type (field-access (ident "ProcessChpOnly") "T") (actuals (ident "c") (ident "R")))))))))
