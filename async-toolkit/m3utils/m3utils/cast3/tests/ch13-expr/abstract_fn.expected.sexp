(cast3-file
  (interface "AbstractFn"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "crep" (represents-type (ident "color") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AbstractFn" (exports "AbstractFn")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (var-decl "r" (ident "crep")) (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "c") (val (bit-and (ident "x") (int-lit 3)) (ident "color"))) (assign (ident "r") (rep (ident "c") (ident "crep"))) (assign (ident "c") (abstract (ident "r"))) (send (ident "R") (call "ord" (ident "c")))))))))))
