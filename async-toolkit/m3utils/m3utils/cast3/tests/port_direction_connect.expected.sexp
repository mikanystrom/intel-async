(cast3-file
  (generic-interface "Src" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (ident "W"))))))
  (interface "DirConflict"
    (import (ident "Src"))
    (type-opaque "T" (process-type)))
  (module "DirConflict" (exports "DirConflict")
    (import (ident "Src"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c" (slack (int-lit 1)))
        (instance "s1" (instantiated-type (inst-type (ident "Src") (actuals (int-lit 8)) "T") (actuals (ident "c"))))
        (instance "s2" (instantiated-type (inst-type (ident "Src") (actuals (int-lit 8)) "T") (actuals (ident "c")))))))))
