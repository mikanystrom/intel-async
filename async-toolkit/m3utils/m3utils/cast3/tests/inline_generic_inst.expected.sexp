(cast3-file
  (generic-interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Buf" (exports "Buf")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal (ident "T") (process
      (subcells
        (instance "c" (channel-type (bits-type (int-lit 8))))
        (instance "d" (channel-type (bits-type (int-lit 8))))
        (instance "b" (instantiated-type (inst-type (ident "Buf") (actuals (int-lit 8)) "T") (actuals (ident "c") (ident "d")))))))))
