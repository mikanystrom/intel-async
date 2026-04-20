(cast3-file
  (interface "Types"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8))))
  (module "Main" (exports "Main")
    (import-as (ident "Types") "T")
    (from-import (ident "Types") (as "word" "w"))))
