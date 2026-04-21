(cast3-file
  (interface "Cell" (params (param-nat "W"))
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
  (derived-interface "Cell8" (instantiated-type (ident "Cell") (actuals (int-lit 8)))
)
  (module "Chain" (exports "Chain")
    (import (ident "Cell8"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c0" (channel-type (bits-type (int-lit 8))))
        (chan-decl "c1" (channel-type (bits-type (int-lit 8))))
        (chan-decl "c2" (channel-type (bits-type (int-lit 8))))
        (chan-decl "s0" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "L") (ident "c0"))))
        (chan-decl "s1" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "c0") (ident "c1"))))
        (chan-decl "s2" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "c1") (ident "c2"))))
        (chan-decl "s3" (instantiated-type (field-access (ident "Cell8") "T") (actuals (ident "c2") (ident "R")))))))))
