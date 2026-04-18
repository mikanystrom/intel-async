(cast3-file
  (interface "Defs"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8))))
  (interface "Sender"
    (import "Defs")
    (type-opaque "T" (process-type
        (port "out" + (qualified-type "Defs" "word")))))
  (module "Sender" (exports "Sender")
    (from-import "Defs" "word")
    (reveal "T" (process
      (chp
        (send (ident "out") (int-lit 42)))))))
