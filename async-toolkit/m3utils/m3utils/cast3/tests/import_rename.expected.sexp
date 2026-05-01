(cast3-file
  (interface "Types"
    (type-def "word" (integer #f #f 32 ()))
    (type-def "byte" (integer #f #f 8 ())))
  (module "Main" (exports "Main")
    (import-as (id Types) "T")
    (from-import (id Types) (as "word" "w"))))
