(cast3-file
  (generic-interface "Cell" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Cell" (exports "Cell")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
  (interface "Chain"
    (const-def "N" (int-lit 4))
    (const-def "W" (int-lit 8))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Cell8" (instantiated-type (ident "Cell") (actuals (int-lit 8)))
)
  (module "Chain" (exports "Chain")
    (import (ident "Cell8"))
    (reveal (ident "T") (process
      (subcells
        (instance "c0" (channel-type (bits-type (int-lit 8))))
        (instance "c1" (channel-type (bits-type (int-lit 8))))
        (instance "c2" (channel-type (bits-type (int-lit 8))))
        (instance "s0" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "L") (ident "c0"))))
        (instance "s1" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "c0") (ident "c1"))))
        (instance "s2" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "c1") (ident "c2"))))
        (instance "s3" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "c2") (ident "R")))))))))
