(cast3-file
  (interface "AssignEnumSame"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssignEnumSame" (exports "AssignEnumSame")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (ident "color")) (var-decl "b" (ident "color")) (seq (assign (ident "a") (field-access (ident "color") "green")) (assign (ident "b") (ident "a")) (send (ident "R") (call "ord" (ident "b")))))))))))
