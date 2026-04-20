(cast3-file
  (interface "SubcellNamed"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SubcellNamed" (exports "SubcellNamed")
    (import (ident "ProcessChpOnly"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "s0"
          (field-access (ident "ProcessChpOnly") "T")
          (bindings (named-binding "L" (ident "L")) (named-binding "R" (ident "c"))))
        (new-instance "s1"
          (field-access (ident "ProcessChpOnly") "T")
          (bindings (named-binding "L" (ident "c")) (named-binding "R" (ident "R")))))))))
