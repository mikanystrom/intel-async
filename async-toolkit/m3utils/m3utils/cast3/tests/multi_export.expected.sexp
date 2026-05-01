(cast3-file
  (interface "Main"
    (type-def "word" (integer #f #f 32 ())))
  (interface "Extra"
    (type-def "byte" (integer #f #f 8 ())))
  (module "Main" (exports (id Main) (id Extra))
    (import (id Extra))))
