(cast3-file
  (generic-interface "Merge" (params (param-nat "W"))
    (type-opaque "T"
      (process-type
        (port "A" - (bits-type (ident "W")))
        (port "B" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Merge" (params (param-nat "W")) (exports "Merge")
    (reveal "T" (process
      (chp
        (loop
          (sel
            (guard (probe (ident "A"))
              (seq
                (var-decl "a" (bits-type (ident "W")))
                (recv (ident "A") (ident "a"))
                (send (ident "R") (ident "a"))))
            (guard (probe (ident "B"))
              (seq
                (var-decl "b" (bits-type (ident "W")))
                (recv (ident "B") (ident "b"))
                (send (ident "R") (ident "b"))))))))))
  (interface "Merge4x8"
    (type-opaque "T"
      (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "C" - (bits-type (int-lit 8)))
        (port "D" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Merge4x8" (exports "Merge4x8")
    (import "Merge")
    (reveal "T" (process
      (subcells
        (chan-decl "x" (channel-type (bits-type (int-lit 8))))
        (chan-decl "y" (channel-type (bits-type (int-lit 8))))
        (instance "m0"
          (qualified-type "Merge" "T")
          (actuals (int-lit 8))
          (bindings (ident "A") (ident "B") (ident "x")))
        (instance "m1"
          (qualified-type "Merge" "T")
          (actuals (int-lit 8))
          (bindings (ident "C") (ident "D") (ident "y")))
        (instance "top"
          (qualified-type "Merge" "T")
          (actuals (int-lit 8))
          (bindings (ident "x") (ident "y") (ident "R"))))))))
