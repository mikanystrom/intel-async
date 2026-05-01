(cast3-file
  (interface "Defs"
    (type-def "word" (integer #f #f 32 ()))
    (type-def "byte" (integer #f #f 8 ()))
    (type-def "flag" (boolean #f)))
  (interface "Aux"
    (type-def "addr" (integer #f #f 16 ())))
  (module "Main" (exports "Main")
    (import (id Defs))
    (import (id Aux))
    (from-import (id Defs) "word")
    (from-import (id Defs) "byte")))
