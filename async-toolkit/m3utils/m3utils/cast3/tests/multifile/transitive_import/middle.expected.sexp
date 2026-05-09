(cast3-file
  (interface "Middle"
    (import (id Base))
    (type-def pair (record-type
        (field "a" (member-access (id Base) value))
        (field "b" (member-access (id Base) value))))))
