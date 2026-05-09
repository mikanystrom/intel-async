(cast3-file
  (interface "Middle"
    (import (id Inner))
    (type-def word (member-access (id Inner) word))
    (const-def SIZE (member-access (id Inner) SIZE))))
