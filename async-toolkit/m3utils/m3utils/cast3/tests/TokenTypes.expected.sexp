(cast3-file
  (interface "TokenTypes"
    (type-def token_a (integer #f #f 16 (0 65535))))
  (interface "WidgetTypes"
    (type-def token_b (integer #f #f 16 (0 65535))))
  (interface "CrossBrand"
    (import (id TokenTypes))
    (import (id WidgetTypes))
    (type-opaque T (process-type
        (port A - (member-access (id TokenTypes) token_a))
        (port B + (member-access (id WidgetTypes) token_b)))))
  (module "CrossBrand" (exports "CrossBrand")
    (import (id TokenTypes))
    (import (id WidgetTypes))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (member-access (id TokenTypes) token_a) none)) (do
          (#t (sequence (recv (id A) (id a)) (send (id B) (id a)))))))))))
