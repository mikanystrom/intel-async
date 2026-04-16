(cast3-file
  (generic-interface "FPTypes" (params (param-nat "E") (param-nat "M"))
    (const-def "WIDTH" (add (add (int-lit 1) (ident "E")) (ident "M")))
    (const-def "BIAS" (sub (exp (int-lit 2) (sub (ident "E") (int-lit 1))) (int-lit 1)))
    (type-def "T" (bits-type (ident "WIDTH"))))
  (interface-inst "SP" "FPTypes" (actuals (int-lit 8) (int-lit 23)))
  (interface-inst "DP" "FPTypes" (actuals (int-lit 11) (int-lit 52)))
  (generic-interface "FPAdd" (params (param-interface "Types"))
    (type-opaque "T" (process-type
        (port "A" - (qualified-type "Types" "T"))
        (port "B" - (qualified-type "Types" "T"))
        (port "R" + (qualified-type "Types" "T")))))
  (generic-module "FPAdd" (params (param-interface "Types")) (exports "FPAdd")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (qualified-type "Types" "T")) (var-decl "b" (qualified-type "Types" "T")) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (send (ident "R") (add (ident "a") (ident "b"))))))))))
  (interface-inst "FPAddSP" "FPAdd" (actuals (ident "SP")))
  (interface-inst "FPAddDP" "FPAdd" (actuals (ident "DP")))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "a" (channel-type (bits-type (int-lit 32))))
        (chan-decl "b" (channel-type (bits-type (int-lit 32))))
        (chan-decl "r" (channel-type (bits-type (int-lit 32))))
        (new-instance "add"
          (qualified-type "FPAddSP" "T")
          (bindings (ident "a") (ident "b") (ident "r"))))))))
