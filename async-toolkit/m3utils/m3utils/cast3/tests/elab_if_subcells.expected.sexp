(cast3-file
  (interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface "Wrapper" (params (param-nat "W") (param-bool "UseFast"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Wrapper" (exports "Wrapper")
    (import (ident "Buf"))
    (reveal (ident "T") (process
      (subcells
        (elab-if (eq (ident "UseFast") (bool-lit #t))         (new-instance "b"
          (inst-type (ident "FastBuf") (actuals (ident "W")) "T")
          (bindings (ident "L") (ident "R"))))
        (elab-if (eq (ident "UseFast") (bool-lit #f))         (new-instance "b"
          (inst-type (ident "Buf") (actuals (ident "W")) "T")
          (bindings (ident "L") (ident "R")))))))))
