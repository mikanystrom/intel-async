(cast3-file
  (interface "AbstractFn"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "crep" (represents-type (named-type "color") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AbstractFn" (exports "AbstractFn")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (var-decl "r" (named-type "crep")) (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "c") (val (bit-and (ident "x") (int-lit 3)) (named-type "color"))) (assign (ident "r") (rep (ident "c") (named-type "crep"))) (assign (ident "c") (abstract (ident "r"))) (send (ident "R") (ord (ident "c")))))))))))
