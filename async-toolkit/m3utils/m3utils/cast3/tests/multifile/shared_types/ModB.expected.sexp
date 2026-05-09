(cast3-file
  (interface "ModB"
    (import (id Types))
    (type-opaque T (process-type
        (port Out + (member-access (id Types) word)))))
  (module "ModB" (exports "ModB")
    (import (id Types))
    (reveal (id T) (process
      (chp
        (send (id Out) 1))))))
