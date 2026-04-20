(cast3-file
  (interface "RepAbstract"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (ident "color") (encoding-named "onehot")))
    (type-opaque "T" (process-type
        (port "L" - (ident "color_enc"))
        (port "R" + (ident "color")))))
  (module "RepAbstract" (exports "RepAbstract")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color_enc")) (loop
          (seq (recv (ident "L") (ident "c")) (send (ident "R") (abstract (ident "c"))))))))))))
