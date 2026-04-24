(cast3-file
  (interface "SubcellChannel"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SubcellChannel" (exports "SubcellChannel")
    (import (ident "ProcessChpOnly"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c" (slack (int-lit 1)))
        (instance "s0" (instantiated-type (field-access (ident "ProcessChpOnly") "T") (actuals (ident "L") (ident "c"))))
        (instance "s1" (instantiated-type (field-access (ident "ProcessChpOnly") "T") (actuals (ident "c") (ident "R")))))))))
