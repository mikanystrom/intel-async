(cast3-file
  (generic-interface "SubcellElabLoop" (params (param-nat "N"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SubcellElabLoop" (exports "SubcellElabLoop")
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8)))))))))
