(cast3-file
  (interface "Types"
    (type-def "word" (integer #f #f 32 ()))
    (const-def "W" 32))
  (interface "User"
    (from-import (id Types) "word")
    (type-opaque "T" (process-type
        (port "In" - (id word))
        (port "Out" + (id word))))))
