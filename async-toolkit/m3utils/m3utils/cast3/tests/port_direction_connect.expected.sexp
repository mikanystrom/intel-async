(cast3-file
  (interface "Src" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (ident "W"))))))
  (interface "DirConflict"
    (import (ident "Src"))
    (type-opaque "T" (process-type)))
  (module "DirConflict" (exports "DirConflict")
    (import (ident "Src"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "s1"
          (inst-type (ident "Src") (actuals (int-lit 8)) "T")
          (bindings (ident "c")))
        (new-instance "s2"
          (inst-type (ident "Src") (actuals (int-lit 8)) "T")
          (bindings (ident "c"))))))))
