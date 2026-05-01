(cast3-file
  (interface "Encoding"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_onehot" (represents-type (ident "color") (encoding-named "onehot")))
    (type-def "color_ord" (represents-type (ident "color") (encoding-named "ord")))
    (type-def "color_custom" (represents-type (ident "color") (encoding-explicit ("color.red" 1) ("color.green" 4) ("color.blue" 8))))
    (type-opaque "T" (process-type
        (port "L" - (ident "color"))
        (port "R" + (ident "color_onehot")))))
  (module "Encoding" (exports "Encoding")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "c" (ident "color")) (var-decl "r" (ident "color_onehot")) (var-decl "c2" (ident "color")) (seq (recv (ident "L") (ident "c")) (assign (ident "r") (rep (ident "c") (ident "color_onehot"))) (assign (ident "c2") (abstract (ident "r"))) (send (ident "R") (rep (ident "c2") (ident "color_onehot"))))))))))))
