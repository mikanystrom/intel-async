(cast3-file
  (interface "Top"
    (import (ident "ModA"))
    (import (ident "ModB"))
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (import (ident "ModA"))
    (import (ident "ModB"))
    (reveal (ident "T") (process
      (subcells
        (instance "ca" (channel-type (bits-type (int-lit 32))))
        (instance "cb" (channel-type (bits-type (int-lit 32))))
        (instance "a" (instantiated-type (field-access (ident "ModA") "T") (actuals (ident "ca"))))
        (instance "b" (instantiated-type (field-access (ident "ModB") "T") (actuals (ident "cb")))))))))
