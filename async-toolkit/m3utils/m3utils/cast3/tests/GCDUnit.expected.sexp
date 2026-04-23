(cast3-file
  (generic-interface "GCDUnit" (params (param-nat "W"))
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (ident "W")))
        (field "b" (nat-sugar-type (ident "W")))))
    (type-opaque "T" (process-type
        (port "In" - (ident "pair"))
        (port "Result" + (nat-sugar-type (ident "W"))))))
  (module "GCDUnit" (exports "GCDUnit")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "p" (ident "pair")) (var-decl "a" (nat-sugar-type (ident "W"))) (var-decl "b" (nat-sugar-type (ident "W"))) (seq (recv (ident "In") (ident "p")) (assign (ident "a") (field-access (ident "p") "a")) (assign (ident "b") (field-access (ident "p") "b")) (loop
          (sel
                (guard (ne (ident "a") (ident "b"))
                  (sel
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "a") (sub (ident "a") (ident "b"))))
                (guard (gt (ident "b") (ident "a"))
                  (assign (ident "b") (sub (ident "b") (ident "a")))))))) (send (ident "Result") (ident "a"))))))))))
  (generic-interface "DualGCD" (params (param-nat "W"))
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (ident "W")))
        (field "b" (nat-sugar-type (ident "W")))))
    (type-opaque "T" (process-type
        (port "In0" - (ident "pair"))
        (port "In1" - (ident "pair"))
        (port "Result" + (nat-sugar-type (ident "W"))))))
  (module "DualGCD" (exports "DualGCD")
    (import (ident "GCDUnit"))
    (reveal (ident "T") (process
      (subcells
        (instance "r0" (channel-type (nat-sugar-type (ident "W"))))
        (instance "r1" (channel-type (nat-sugar-type (ident "W"))))
        (instance "g0" (instantiated-type (inst-type (ident "GCDUnit") (actuals (ident "W")) "T") (actuals (ident "In0") (ident "r0"))))
        (instance "g1" (instantiated-type (inst-type (ident "GCDUnit") (actuals (ident "W")) "T") (actuals (ident "In1") (ident "r1")))))       (chp
        (loop
          (sel
                (guard (probe (ident "r0"))
                  (chp-block (seq (var-decl "v" (nat-sugar-type (ident "W"))) (seq (recv (ident "r0") (ident "v")) (send (ident "Result") (ident "v"))))))
                (guard (probe (ident "r1"))
                  (chp-block (seq (var-decl "v" (nat-sugar-type (ident "W"))) (seq (recv (ident "r1") (ident "v")) (send (ident "Result") (ident "v")))))))))))))
