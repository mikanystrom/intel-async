(cast3-file
  (interface "PortCompatSource"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (interface "PortCompatSink"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8))))))
  (interface "PortCompatTop"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PortCompatSource" (exports "PortCompatSource")
    (reveal "(ident "T")" (process
      (chp
        (send (ident "Out") (int-lit 42))))))
  (module "PortCompatSink" (exports "PortCompatSink")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (skip))))))))
  (module "PortCompatTop" (exports "PortCompatTop")
    (import (ident "PortCompatSource"))
    (import (ident "PortCompatSink"))
    (reveal "(ident "T")" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "src"
          (field-access (ident "PortCompatSource") "T")
          (bindings (ident "c")))
        (new-instance "snk"
          (field-access (ident "PortCompatSink") "T")
          (bindings (ident "c"))))))))
