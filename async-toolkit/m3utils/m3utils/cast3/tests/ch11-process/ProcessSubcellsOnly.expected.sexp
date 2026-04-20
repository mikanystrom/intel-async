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
        (new-instance "s0"
          (qualified-type "ProcessChpOnly" "T")
          (bindings (ident "L") (ident "c")))
        (new-instance "s1"
          (qualified-type "ProcessChpOnly" "T")
          (bindings (ident "c") (ident "R"))))))))
