(cast3-file
  (generic-interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (generic-interface "Wrapper" (params (param-nat "W") (param-bool "UseFast"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (module "Wrapper" (exports "Wrapper")
    (import (ident "Buf"))
    (reveal (ident "T") (process
      (subcells
        (elab-if (eq (ident "UseFast") (bool-lit #t))         (instance "b" (instantiated-type (inst-type (ident "FastBuf") (actuals (ident "W")) "T") (actuals (ident "L") (ident "R")))))
        (elab-if (eq (ident "UseFast") (bool-lit #f))         (instance "b" (instantiated-type (inst-type (ident "Buf") (actuals (ident "W")) "T") (actuals (ident "L") (ident "R"))))))))))
