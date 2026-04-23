(cast3-file
  (generic-interface "Merge" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "A" - (bits-type (ident "W")))
        (port "B" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Merge" (exports "Merge")
    (reveal (ident "T") (process
      (chp
        (loop
          (sel
                (guard (probe (ident "A"))
                  (chp-block (seq (var-decl "a" (bits-type (ident "W"))) (seq (recv (ident "A") (ident "a")) (send (ident "R") (ident "a"))))))
                (guard (probe (ident "B"))
                  (chp-block (seq (var-decl "b" (bits-type (ident "W"))) (seq (recv (ident "B") (ident "b")) (send (ident "R") (ident "b"))))))))))))
  (interface "Merge4x8"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "C" - (bits-type (int-lit 8)))
        (port "D" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Merge4x8" (exports "Merge4x8")
    (import (ident "Merge"))
    (reveal (ident "T") (process
      (subcells
        (instance "x" (channel-type (bits-type (int-lit 8))))
        (instance "y" (channel-type (bits-type (int-lit 8))))
        (instance "m0" (instantiated-type (inst-type (ident "Merge") (actuals (int-lit 8)) "T") (actuals (ident "A") (ident "B") (ident "x"))))
        (instance "m1" (instantiated-type (inst-type (ident "Merge") (actuals (int-lit 8)) "T") (actuals (ident "C") (ident "D") (ident "y"))))
        (instance "top" (instantiated-type (inst-type (ident "Merge") (actuals (int-lit 8)) "T") (actuals (ident "x") (ident "y") (ident "R")))))))))
