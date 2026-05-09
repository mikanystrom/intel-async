(cast3-file
  (interface "Top"
    (import (id ModA))
    (import (id ModB))
    (type-opaque T (process-type)))
  (module "Top" (exports "Top")
    (import (id ModA))
    (import (id ModB))
    (reveal (id T) (process
      (subcells
        (chan-decl ca (slack 1))
        (chan-decl cb (slack 1))
        (instance a (instantiated-type (member-access (id ModA) T) (actuals (id ca))))
        (instance b (instantiated-type (member-access (id ModB) T) (actuals (id cb)))))))))
