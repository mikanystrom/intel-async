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
        (chan-decl "ca" (slack (int-lit 1)))
        (chan-decl "cb" (slack (int-lit 1)))
        (instance "a" (instantiated-type (field-access (ident "ModA") "T") (actuals (ident "ca"))))
        (instance "b" (instantiated-type (field-access (ident "ModB") "T") (actuals (ident "cb")))))))))
