(cast3-file
  (generic-interface "SubcellElabIf" (params (param-nat "N"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SubcellElabIf" (exports "SubcellElabIf")
    (import "ProcessChpOnly")
    (reveal "T" (process
      (subcells
        (elab-if (eq (ident "N") (int-lit 1))         (new-instance "buf"
          (qualified-type "ProcessChpOnly" "T")
          (bindings (ident "L") (ident "R")))))))))
