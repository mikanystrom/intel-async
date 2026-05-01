(cast3-file
  (interface "Pub"
    (type-def "T" (integer #f #f 8 (0 255))))
  (interface "User"
    (from-import (id Pub) "Secret")
    (type-def "U" (id Secret))))
