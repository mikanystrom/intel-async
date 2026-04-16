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
  (interface-inst "Buf8" "Buf" (actuals (int-lit 8)))
  (module-inst "Buf8" "Buf" (actuals (int-lit 8))))
