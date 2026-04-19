(cast3-file
  (generic-interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Wrapper" (params (param-nat "W") (param-bool "UseFast"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-module "Wrapper" (params (param-nat "W") (param-bool "UseFast")) (exports "Wrapper")
    (import "Buf")
    (reveal "T" (process
      (subcells
        (elab-if (eq (ident "UseFast") (bool-lit #t))         (new-instance "b"
          (inst-type "(qualified-type "FastBuf" "T")" (actuals (ident "W")) "")
          (bindings (ident "L") (ident "R"))))
        (elab-if (eq (ident "UseFast") (bool-lit #f))         (new-instance "b"
          (inst-type "(qualified-type "Buf" "T")" (actuals (ident "W")) "")
          (bindings (ident "L") (ident "R")))))))))
