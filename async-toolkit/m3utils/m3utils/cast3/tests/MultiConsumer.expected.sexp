(cast3-file
  (interface "MultiConsumer"
    (import "MultiProvider")
    (type-opaque "T" (process-type)))
  (module "MultiConsumer" (exports "MultiConsumer")
    (import "MultiProvider")
    (reveal "T" (process
      (subcells
        (chan-decl "ch" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "provider"
          (qualified-type "MultiProvider" "T")
          (bindings (ident "ch"))))))))
