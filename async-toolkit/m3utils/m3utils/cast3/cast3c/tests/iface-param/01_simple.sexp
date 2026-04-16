(cast3-file
  (interface "Int"
    (type-def "T" (nat-sugar-type (int-lit 8))))
  (generic-interface "List" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "L" - (qualified-type "Elem" "T"))
        (port "R" + (qualified-type "Elem" "T")))))
  (generic-module "List" (params (param-interface "Elem")) (exports "List")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (qualified-type "Elem" "T")) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
  (interface-inst "IntList" "List" (actuals (ident "Int")))
  (generic-interface "Producer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (ident "W"))))))
  (generic-module "Producer" (params (param-nat "W")) (exports "Producer")
    (reveal "T" (process
      (chp
        (seq (var-decl "i" (nat-sugar-type (ident "W"))) (assign (ident "i") (int-lit 0)) (loop
          (seq (send (ident "R") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1))))))))))
  (generic-interface "Consumer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (ident "W"))))))
  (generic-module "Consumer" (params (param-nat "W")) (exports "Consumer")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (ident "W"))) (loop
          (recv (ident "L") (ident "x"))))))))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (chan-decl "d" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "src"
          (qualified-type "Producer" "T")
          (actuals (int-lit 8))
          (bindings (ident "c")))
        (new-instance "buf"
          (qualified-type "IntList" "T")
          (bindings (ident "c") (ident "d")))
        (instance "sink"
          (qualified-type "Consumer" "T")
          (actuals (int-lit 8))
          (bindings (ident "d"))))))))
