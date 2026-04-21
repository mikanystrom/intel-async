(cast3-file
  (interface "Defs"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8)))
    (type-def "flag" (bool-type)))
  (interface "Aux"
    (type-def "addr" (bits-type (int-lit 16))))
  (module "Main" (exports "Main")
    (import (ident "Defs"))
    (import (ident "Aux"))
    (from-import (ident "Defs") "word")
    (from-import (ident "Defs") "byte")))
