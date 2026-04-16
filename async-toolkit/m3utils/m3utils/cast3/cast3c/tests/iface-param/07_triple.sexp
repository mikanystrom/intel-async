(cast3-file
  (generic-interface "FiniteInt" (params (param-nat "N"))
    (type-def "T" (nat-sugar-type (ident "N")))
    (const-def "WIDTH" (ident "N")))
  (generic-interface "Pair" (params (param-interface "A") (param-interface "B"))
    (type-def "T" (nat-sugar-type (add (field-access (ident "A") "WIDTH") (field-access (ident "B") "WIDTH"))))
    (const-def "WIDTH" (add (field-access (ident "A") "WIDTH") (field-access (ident "B") "WIDTH"))))
  (generic-interface "List" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "L" - (qualified-type "Elem" "T"))
        (port "R" + (qualified-type "Elem" "T")))))
  (generic-module "List" (params (param-interface "Elem")) (exports "List")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (qualified-type "Elem" "T")) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
  (interface-inst "Int8" "FiniteInt" (actuals (int-lit 8)))
  (interface-inst "IntPair" "Pair" (actuals (ident "Int8") (ident "Int8")))
  (interface-inst "PairList" "List" (actuals (ident "IntPair")))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 16))))
        (chan-decl "d" (channel-type (nat-sugar-type (int-lit 16))))
        (new-instance "p"
          (qualified-type "PairList" "T")
          (bindings (ident "c") (ident "d"))))))))
