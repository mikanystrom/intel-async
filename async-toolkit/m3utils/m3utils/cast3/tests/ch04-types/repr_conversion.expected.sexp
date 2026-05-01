(cast3-file
  (interface "ReprConversion"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (ident "color") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReprConversion" (exports "ReprConversion")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (var-decl "e" (ident "color_enc")) (var-decl "raw" (bits-type (int-lit 8))) (seq (assign (ident "c") (field-access (ident "color") "green")) (assign (ident "e") (rep (ident "c") (ident "color_enc"))) (assign (ident "c") (abstract (ident "e"))) (assign (ident "c") (decode (ident "raw") (ident "color"))) (send (ident "R") (call "ord" (ident "c")))))))))))
