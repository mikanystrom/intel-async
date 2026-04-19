(cast3-file
  (interface "DefaultInitAll"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DefaultInitAll" (exports "DefaultInitAll")
    (reveal "T" (process
      (chp
        (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "s" (sbits-type (int-lit 8))) (var-decl "flag" (bool-type)) (var-decl "c" (named-type "color")) (send (ident "R") (ident "n")) (send (ident "R") (ident "b")) (send (ident "R") (ident "s")) (send (ident "R") (b2i (ident "flag"))) (send (ident "R") (ord (ident "c")))))))))
