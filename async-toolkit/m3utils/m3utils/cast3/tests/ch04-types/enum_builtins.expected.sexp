(cast3-file
  (interface "EnumBuiltins"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnumBuiltins" (exports "EnumBuiltins")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (assign (ident "c") (first (named-type "color"))) (send (ident "R") (ord (ident "c"))) (assign (ident "c") (succ (ident "c"))) (send (ident "R") (ord (ident "c"))) (assign (ident "c") (last (named-type "color"))) (send (ident "R") (ord (ident "c"))) (assign (ident "c") (pred (ident "c"))) (send (ident "R") (ord (ident "c"))) (assign (ident "c") (val (int-lit 2) (named-type "color"))) (send (ident "R") (ord (ident "c")))))))))
