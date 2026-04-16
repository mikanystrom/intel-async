(cast3-file
  (interface "F18NamedType"
    (type-def "word" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "R" + (named-type "word")))))
  (module "F18NamedType" (exports "F18NamedType")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (named-type "word")) (assign (ident "x") (int-lit 3735928559)) (send (ident "R") (ident "x"))))))))
