(cast3-file
  (interface "Encoding"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_onehot"
      (represents-type (named-type "color") (encoding-named "onehot")))
    (type-def "color_ord"
      (represents-type (named-type "color") (encoding-named "ord")))
    (type-def "color_custom"
      (represents-type (named-type "color")
        (encoding-explicit ("red" 1) ("green" 4) ("blue" 8))))
    (type-opaque "T"
      (process-type
        (port "L" - (named-type "color"))
        (port "R" + (named-type "color_onehot")))))
  (module "Encoding" (exports "Encoding")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "c" (named-type "color"))
            (recv (ident "L") (ident "c"))
            (var-decl "r" (named-type "color_onehot"))
            (assign (ident "r") (rep (ident "c") (named-type "color_onehot")))
            (var-decl "c2" (named-type "color"))
            (assign (ident "c2") (abstract (ident "r")))
            (send (ident "R") (rep (ident "c2") (named-type "color_onehot"))))))))))
