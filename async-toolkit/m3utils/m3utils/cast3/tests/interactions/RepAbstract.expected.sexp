(cast3-file
  (interface "RepAbstract"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (named-type "color") (encoding-named "onehot")))
    (type-opaque "T" (process-type
        (port "L" - (named-type "color_enc"))
        (port "R" + (named-type "color")))))
  (module "RepAbstract" (exports "RepAbstract")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color_enc")) (chp-block (loop
          (seq (recv (ident "L") (ident "c")) (send (ident "R") (abstract (ident "c"))))))))))))
