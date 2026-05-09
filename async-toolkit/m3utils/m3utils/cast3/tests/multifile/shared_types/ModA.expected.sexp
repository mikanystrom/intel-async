(cast3-file
  (interface "ModA"
    (import (id Types))
    (type-opaque T (process-type
        (port Out + (member-access (id Types) word)))))
  (module "ModA" (exports "ModA")
    (import (id Types))
    (reveal (id T) (process
      (chp
        (send (id Out) 0))))))
