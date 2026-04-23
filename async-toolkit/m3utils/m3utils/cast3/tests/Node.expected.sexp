(cast3-file
  (generic-interface "Node" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Node" (exports "Node")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 1)))))))))))
  (interface "Ring"
    (type-opaque "T" (process-type)))
  (module "Ring" (exports "Ring")
    (import (ident "Node"))
    (const-def "N" (int-lit 4))
    (const-def "W" (int-lit 8))
    (reveal (ident "T") (process
      (subcells
        (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1)))
        (instance "c" "i" (channel-type (bits-type (int-lit 8)))))
        (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1)))
        (instance "p" "i" (instantiated-type (inst-type (ident "Node") (actuals (ident "W")) "T") (actuals (array-access (ident "c") (ident "i")) (array-access (ident "c") (mod (add (ident "i") (int-lit 1)) (ident "N"))))))))))))
