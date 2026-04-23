(cast3-file
  (interface "SubcellNamed"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SubcellNamed" (exports "SubcellNamed")
    (import (ident "ProcessChpOnly"))
    (reveal (ident "T") (process
      (subcells
        (instance "c" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "s0" (instantiated-type (field-access (ident "ProcessChpOnly") "T") (actuals (port-map "L" (ident "L")) (port-map "R" (ident "c")))))
        (instance "s1" (instantiated-type (field-access (ident "ProcessChpOnly") "T") (actuals (port-map "L" (ident "c")) (port-map "R" (ident "R"))))))))))
