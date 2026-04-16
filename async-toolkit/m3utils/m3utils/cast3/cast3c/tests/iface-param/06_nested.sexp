(cast3-file
  (generic-interface "FiniteInt" (params (param-nat "N"))
    (type-def "T" (nat-sugar-type (ident "N")))
    (const-def "WIDTH" (ident "N")))
  (generic-interface "List" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "L" - (qualified-type "Elem" "T"))
        (port "R" + (qualified-type "Elem" "T")))))
  (generic-module "List" (params (param-interface "Elem")) (exports "List")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (qualified-type "Elem" "T")) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
  (interface-inst "FiniteInt8" "FiniteInt" (actuals (int-lit 8)))
  (interface-inst "Finite8List" "List" (actuals (ident "FiniteInt8")))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (chan-decl "d" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "lst"
          (qualified-type "Finite8List" "T")
          (bindings (ident "c") (ident "d"))))))))
