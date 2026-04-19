(cast3-file
  (generic-interface "GCDUnit" (params (param-nat "W"))
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (ident "W")))
        (field "b" (nat-sugar-type (ident "W")))))
    (type-opaque "T" (process-type
        (port "In" - (named-type "pair"))
        (port "Result" + (nat-sugar-type (ident "W"))))))
  (generic-module "GCDUnit" (params (param-nat "W")) (exports "GCDUnit")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "p" (named-type "pair")) (recv (ident "In") (ident "p")) (var-decl "a" (nat-sugar-type (ident "W"))) (var-decl "b" (nat-sugar-type (ident "W"))) (assign (ident "a") (field-access (ident "p") "a")) (assign (ident "b") (field-access (ident "p") "b")) (loop
          (sel
                (guard (ne (ident "a") (ident "b"))
                  (sel
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "a") (sub (ident "a") (ident "b"))))
                (guard (gt (ident "b") (ident "a"))
                  (assign (ident "b") (sub (ident "b") (ident "a")))))))) (send (ident "Result") (ident "a"))))))))
  (generic-interface "DualGCD" (params (param-nat "W"))
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (ident "W")))
        (field "b" (nat-sugar-type (ident "W")))))
    (type-opaque "T" (process-type
        (port "In0" - (named-type "pair"))
        (port "In1" - (named-type "pair"))
        (port "Result" + (nat-sugar-type (ident "W"))))))
  (generic-module "DualGCD" (params (param-nat "W")) (exports "DualGCD")
    (import "GCDUnit")
    (reveal "T" (process
      (subcells
        (chan-decl "r0" (channel-type (nat-sugar-type (ident "W"))))
        (chan-decl "r1" (channel-type (nat-sugar-type (ident "W"))))
        (new-instance "g0"
          (inst-type "(qualified-type "GCDUnit" "T")" (actuals (ident "W")) "")
          (bindings (ident "In0") (ident "r0")))
        (new-instance "g1"
          (inst-type "(qualified-type "GCDUnit" "T")" (actuals (ident "W")) "")
          (bindings (ident "In1") (ident "r1"))))       (chp
        (loop
          (sel
                (guard (probe (ident "r0"))
                  (seq (var-decl "v" (nat-sugar-type (ident "W"))) (recv (ident "r0") (ident "v")) (send (ident "Result") (ident "v"))))
                (guard (probe (ident "r1"))
                  (seq (var-decl "v" (nat-sugar-type (ident "W"))) (recv (ident "r1") (ident "v")) (send (ident "Result") (ident "v")))))))))))
