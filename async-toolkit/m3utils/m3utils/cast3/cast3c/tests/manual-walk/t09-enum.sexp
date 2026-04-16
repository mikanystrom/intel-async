(cast3-file
  (interface "T09Enum"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T09Enum" (exports "T09Enum")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "idle")) (send (ident "R") (ord (ident "s")))))))))
