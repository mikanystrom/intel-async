(cast3-file
  (interface "Main"
    (type-def "word" (bits-type (int-lit 32))))
  (interface "Extra"
    (type-def "byte" (bits-type (int-lit 8))))
  (module "Main" (exports (ident "Main") (ident "Extra"))
    (import (ident "Extra"))))
