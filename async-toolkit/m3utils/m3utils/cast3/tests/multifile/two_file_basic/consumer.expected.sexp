(cast3-file
  (interface "Consumer"
    (import "Provider")
    (type-opaque "T" (process-type)))
  (module "Consumer" (exports "Consumer")
    (import "Provider")
    (reveal "T" (process
      (subcells
        (chan-decl "ch" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "p"
          (qualified-type "Provider" "T")
          (bindings (ident "ch"))))))))
