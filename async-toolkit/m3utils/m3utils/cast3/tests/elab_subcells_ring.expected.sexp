(cast3-file
  (interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Ring" (params (param-nat "N"))
    (type-opaque "T" (process-type)))
  (module "Ring" (exports "Ring")
    (import (ident "Cell"))
    (reveal (ident "T") (process
      (subcells
        (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1)))
        (chan-array-decl "c" "i" (channel-type (bits-type (int-lit 8)))))
        (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1)))
        (new-instance "p"
          (inst-type (ident "Cell") (actuals (int-lit 8)) "T")
          (bindings (array-access (ident "c") (ident "i")) (array-access (ident "c") (mod (add (ident "i") (int-lit 1)) (ident "N"))))))
        (elab-if (eq (ident "N") (int-lit 0))         (chan-decl "dummy" (channel-type (bits-type (int-lit 8))))))))))
