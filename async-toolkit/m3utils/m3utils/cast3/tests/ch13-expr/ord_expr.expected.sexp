(cast3-file
  (interface "OrdExpr"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "OrdExpr" (exports "OrdExpr")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (var-decl "n" (bits-type (int-lit 8))) (seq (assign (ident "c") (field-access (ident "color") "green")) (assign (ident "n") (call "ord" (ident "c"))) (send (ident "R") (ident "n"))))))))))
