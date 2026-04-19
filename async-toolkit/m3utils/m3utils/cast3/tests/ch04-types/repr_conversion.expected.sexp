(cast3-file
  (interface "ReprConversion"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (named-type "color") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReprConversion" (exports "ReprConversion")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (var-decl "e" (named-type "color_enc")) (var-decl "raw" (bits-type (int-lit 8))) (assign (ident "c") (ident "green")) (assign (ident "e") (rep (ident "c") (named-type "color_enc"))) (assign (ident "c") (abstract (ident "e"))) (assign (ident "c") (decode (ident "raw") (named-type "color"))) (send (ident "R") (ord (ident "c")))))))))
