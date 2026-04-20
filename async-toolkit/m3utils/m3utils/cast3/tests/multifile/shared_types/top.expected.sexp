(cast3-file
  (interface "Top"
    (import (ident "ModA"))
    (import (ident "ModB"))
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (import (ident "ModA"))
    (import (ident "ModB"))
    (reveal "(ident "T")" (process
      (subcells
        (chan-decl "ca" (channel-type (bits-type (int-lit 32))))
        (chan-decl "cb" (channel-type (bits-type (int-lit 32))))
        (new-instance "a"
          (field-access (ident "ModA") "T")
          (bindings (ident "ca")))
        (new-instance "b"
          (field-access (ident "ModB") "T")
          (bindings (ident "cb"))))))))
