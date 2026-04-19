(cast3-file
  (interface "Top"
    (import "ModA")
    (import "ModB")
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (import "ModA")
    (import "ModB")
    (reveal "T" (process
      (subcells
        (chan-decl "ca" (channel-type (bits-type (int-lit 32))))
        (chan-decl "cb" (channel-type (bits-type (int-lit 32))))
        (new-instance "a"
          (qualified-type "ModA" "T")
          (bindings (ident "ca")))
        (new-instance "b"
          (qualified-type "ModB" "T")
          (bindings (ident "cb"))))))))
