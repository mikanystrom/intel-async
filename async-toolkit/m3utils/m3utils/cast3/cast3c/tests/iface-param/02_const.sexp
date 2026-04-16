(cast3-file
  (interface "Width"
    (const-def "W" (int-lit 32)))
  (generic-interface "Buf" (params (param-interface "Cfg"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (field-access (ident "Cfg") "W")))
        (port "R" + (bits-type (field-access (ident "Cfg") "W"))))))
  (generic-module "Buf" (params (param-interface "Cfg")) (exports "Buf")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (field-access (ident "Cfg") "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
  (interface-inst "Buf32" "Buf" (actuals (ident "Width")))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (bits-type (int-lit 32))))
        (chan-decl "d" (channel-type (bits-type (int-lit 32))))
        (new-instance "b"
          (qualified-type "Buf32" "T")
          (bindings (ident "c") (ident "d"))))))))
