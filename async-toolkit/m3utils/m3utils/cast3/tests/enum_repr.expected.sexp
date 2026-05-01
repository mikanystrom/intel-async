(cast3-file
  (interface "Encoding"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_onehot" (represents-type (id color) (encoding-named "onehot")))
    (type-def "color_ord" (represents-type (id color) (encoding-named "ord")))
    (type-def "color_custom" (represents-type (id color) (encoding-explicit ("color.red" 1) ("color.green" 4) ("color.blue" 8))))
    (type-opaque "T" (process-type
        (port "L" - (id color))
        (port "R" + (id color_onehot)))))
  (module "Encoding" (exports "Encoding")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "c" (id color)) (var-decl "r" (id color_onehot)) (var-decl "c2" (id color)) (sequence (recv (id L) (id c)) (assign (id r) (rep (id c) (id color_onehot))) (assign (id c2) (abstract (id r))) (send (id R) (rep (id c2) (id color_onehot))))))))))))
