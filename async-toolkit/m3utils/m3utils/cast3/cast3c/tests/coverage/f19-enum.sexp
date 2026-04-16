(cast3-file
  (interface "F19Enum"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F19Enum" (exports "F19Enum")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (assign (ident "c") (ident "green")) (send (ident "R") (ord (ident "c")))))))))
