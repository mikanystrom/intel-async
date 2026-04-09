(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Ring4"
    (type-opaque "T" (process-type)))
  (module "Ring4" (exports "Ring4")
    (import "Cell")
    (const-def "N" (int-lit 4))
    (reveal "T" (process
      (subcells
        (chan-decl "c" (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (channel-type (bits-type (int-lit 8)))))
        (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1)))
        (instance "p"
          (qualified-type "Cell" "T")
          (actuals (int-lit 8))
          (bindings (array-access (ident "c") (ident "i")) (array-access (ident "c") (mod (add (ident "i") (int-lit 1)) (ident "N"))))))))))
  (module-extends "FastRing4" "Ring4"
    (elab-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1)))
      (replace "p" (qualified-type "FastCell" "T")))))
