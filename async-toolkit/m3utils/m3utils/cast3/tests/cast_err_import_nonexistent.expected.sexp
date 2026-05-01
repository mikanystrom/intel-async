(cast3-file
  (interface "BadImport"
    (import (id DoesNotExist))
    (type-def "T" (integer #f #f 8 (0 255)))))
