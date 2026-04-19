(cast3-file
  (interface "StrapUser"
    (import "Strapped")
    (type-opaque "T" (process-type)))
  (module "StrapUser" (exports "StrapUser")
    (import "Strapped")
    (reveal "T" (process
      (subcells
        (chan-decl "ch1" (channel-type (bits-type (int-lit 8))))
        (chan-decl "ch2" (channel-type (bits-type (int-lit 8))))
        (new-instance "s0"
          (qualified-type "Strapped" "T")
          (bindings (int-lit 3) (ident "ch1") (ident "ch2"))))))))
