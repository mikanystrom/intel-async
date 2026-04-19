(cast3-file
  (interface "AssignEnumSame"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssignEnumSame" (exports "AssignEnumSame")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (named-type "color")) (var-decl "b" (named-type "color")) (assign (ident "a") (ident "green")) (assign (ident "b") (ident "a")) (send (ident "R") (ord (ident "b")))))))))
