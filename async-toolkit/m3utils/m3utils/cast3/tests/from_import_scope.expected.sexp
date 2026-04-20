(cast3-file
  (interface "Defs"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8))))
  (interface "Sender"
    (import (ident "Defs"))
    (type-opaque "T" (process-type
        (port "out" + (field-access (ident "Defs") "word")))))
  (module "Sender" (exports "Sender")
    (from-import (ident "Defs") "word")
    (reveal (ident "T") (process
      (chp
        (send (ident "out") (int-lit 42)))))))
