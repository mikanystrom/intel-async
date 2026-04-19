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
    (reveal "T" (process
      (chp
        (send (ident "Out") (int-lit 42))))))
  (module "PortCompatSink" (exports "PortCompatSink")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "In") (ident "x")) (skip))))))
  (module "PortCompatTop" (exports "PortCompatTop")
    (import "PortCompatSource")
    (import "PortCompatSink")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "src"
          (qualified-type "PortCompatSource" "T")
          (bindings (ident "c")))
        (new-instance "snk"
          (qualified-type "PortCompatSink" "T")
          (bindings (ident "c"))))))))
