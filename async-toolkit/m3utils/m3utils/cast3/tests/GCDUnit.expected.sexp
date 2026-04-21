(cast3-file
  (interface "GCDUnit" (params (param-nat "W"))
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
  (interface "DualGCD" (params (param-nat "W"))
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
        (chan-decl "r0" (channel-type (nat-sugar-type (ident "W"))))
        (chan-decl "r1" (channel-type (nat-sugar-type (ident "W"))))
        (new-instance "g0"
          (inst-type (ident "GCDUnit") (actuals (ident "W")) "T")
          (bindings (ident "In0") (ident "r0")))
        (new-instance "g1"
          (inst-type (ident "GCDUnit") (actuals (ident "W")) "T")
          (bindings (ident "In1") (ident "r1"))))       (chp
        (loop
          (sel
                (guard (probe (ident "r0"))
                  (chp-block (seq (var-decl "v" (nat-sugar-type (ident "W"))) (seq (recv (ident "r0") (ident "v")) (send (ident "Result") (ident "v"))))))
                (guard (probe (ident "r1"))
                  (chp-block (seq (var-decl "v" (nat-sugar-type (ident "W"))) (seq (recv (ident "r1") (ident "v")) (send (ident "Result") (ident "v")))))))))))))
