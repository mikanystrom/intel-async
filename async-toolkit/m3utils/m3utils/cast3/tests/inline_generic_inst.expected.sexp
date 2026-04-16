(cast3-file
  (generic-interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Buf" (params (param-nat "W")) (exports "Buf")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (ident "W"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (bits-type (int-lit 8))))
        (chan-decl "d" (channel-type (bits-type (int-lit 8))))
        (new-instance "b"
          (inst-type "Buf" (actuals (int-lit 8)) "T")
          (bindings (ident "c") (ident "d"))))))))
