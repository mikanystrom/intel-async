(cast3-file
  (interface "T07NamedType"
    (type-def "word" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (named-type "word")))))
  (module "T07NamedType" (exports "T07NamedType")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (named-type "word")) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
