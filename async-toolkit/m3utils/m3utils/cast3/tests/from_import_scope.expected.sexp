(cast3-file
  (interface "Defs"
    (type-def "word" (integer #f #f 32 ()))
    (type-def "byte" (integer #f #f 8 ())))
  (interface "Sender"
    (import (id Defs))
    (type-opaque "T" (process-type
        (port "out" + (member-access (id Defs) word)))))
  (module "Sender" (exports "Sender")
    (from-import (id Defs) "word")
    (reveal (id T) (process
      (chp
        (send (id out) 42))))))
