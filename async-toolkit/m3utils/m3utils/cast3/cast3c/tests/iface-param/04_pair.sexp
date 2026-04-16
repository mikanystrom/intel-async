(cast3-file
  (interface "Half"
    (type-def "T" (nat-sugar-type (int-lit 8)))
    (const-def "W" (int-lit 8)))
  (interface "Full"
    (type-def "T" (nat-sugar-type (int-lit 16)))
    (const-def "W" (int-lit 16)))
  (generic-interface "Pair" (params (param-interface "A") (param-interface "B"))
    (type-opaque "T" (process-type
        (port "InA" - (qualified-type "A" "T"))
        (port "InB" - (qualified-type "B" "T"))
        (port "Out" + (nat-sugar-type (add (field-access (ident "A") "W") (field-access (ident "B") "W")))))))
  (generic-module "Pair" (params (param-interface "A") (param-interface "B")) (exports "Pair")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (qualified-type "A" "T")) (var-decl "b" (qualified-type "B" "T")) (var-decl "s" (nat-sugar-type (add (field-access (ident "A") "W") (field-access (ident "B") "W")))) (recv (ident "InA") (ident "a")) (recv (ident "InB") (ident "b")) (assign (ident "s") (add (ident "a") (ident "b"))) (send (ident "Out") (ident "s")))))))
  (interface-inst "HalfFull" "Pair" (actuals (ident "Half") (ident "Full")))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "ca" (channel-type (nat-sugar-type (int-lit 8))))
        (chan-decl "cb" (channel-type (nat-sugar-type (int-lit 16))))
        (chan-decl "co" (channel-type (nat-sugar-type (int-lit 24))))
        (new-instance "p"
          (qualified-type "HalfFull" "T")
          (bindings (ident "ca") (ident "cb") (ident "co"))))))))
