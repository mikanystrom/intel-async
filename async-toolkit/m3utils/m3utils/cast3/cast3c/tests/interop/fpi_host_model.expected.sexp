(cast3-file
  (interface "HostTypes"
    (const-def "wordsize" (int-lit 32))
    (type-def "word" (bits-type (int-lit 32))))
  (interface "HostModel"
    (import "HostTypes")
    (type-opaque "T" (process-type
        (port "Cmd" - (qualified-type "HostTypes" "word"))
        (port "Resp" + (qualified-type "HostTypes" "word")))))
  (module "HostModel" (exports "HostModel")
    (import "HostTypes")
    (reveal "T" (external-process (binding "m3" "HostModelM3.Run"))))
  (interface "Requester"
    (import "HostTypes")
    (type-opaque "T" (process-type
        (port "Cmd" + (qualified-type "HostTypes" "word"))
        (port "Resp" - (qualified-type "HostTypes" "word")))))
  (module "Requester" (exports "Requester")
    (import "HostTypes")
    (reveal "T" (process
      (process-type
        (port "Cmd" + (qualified-type "HostTypes" "word"))
        (port "Resp" - (qualified-type "HostTypes" "word")))
      (chp
        (seq (var-decl "r" (qualified-type "HostTypes" "word"))
          (chp-block (seq
            (send (ident "Cmd") (hex-lit 1))
            (recv (ident "Resp") (ident "r"))
            (print (ident "r"))
            (send (ident "Cmd") (hex-lit 2))
            (recv (ident "Resp") (ident "r"))
            (print (ident "r"))
            (send (ident "Cmd") (hex-lit 4294967295))
            (recv (ident "Resp") (ident "r"))
            (print (ident "r"))))))))))
