(cast3-file
  (interface "Types"
    (type-def "T" (nat-sugar-type (int-lit 16)))
    (const-def "WIDTH" (int-lit 16)))
  (generic-interface "Counter" (params (param-interface "Cfg"))
    (const-def "LIMIT" (field-access (ident "Cfg") "WIDTH"))
    (type-opaque "T" (process-type
        (port "R" + (qualified-type "Cfg" "T")))))
  (generic-module "Counter" (params (param-interface "Cfg")) (exports "Counter")
    (reveal "T" (process
      (chp
        (seq (var-decl "i" (qualified-type "Cfg" "T")) (assign (ident "i") (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (ident "LIMIT"))
                  (seq (send (ident "R") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1))))))))))))
  (interface-inst "CounterTypes" "Counter" (actuals (ident "Types")))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 16))))
        (new-instance "ct"
          (qualified-type "CounterTypes" "T")
          (bindings (ident "c"))))))))
