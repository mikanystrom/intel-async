(cast3-file
  (interface "Outer"
    (import (id Middle))
    (type-def MyWord (member-access (id Middle) word))
    (const-def MySize (member-access (id Middle) SIZE))))
