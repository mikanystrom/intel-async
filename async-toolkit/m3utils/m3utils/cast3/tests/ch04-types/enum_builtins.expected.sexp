(cast3-file
  (interface "EnumBuiltins"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnumBuiltins" (exports "EnumBuiltins")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (seq (assign (ident "c") (first (ident "color"))) (send (ident "R") (call "ord" (ident "c"))) (assign (ident "c") (call "succ" (ident "c"))) (send (ident "R") (call "ord" (ident "c"))) (assign (ident "c") (last (ident "color"))) (send (ident "R") (call "ord" (ident "c"))) (assign (ident "c") (call "pred" (ident "c"))) (send (ident "R") (call "ord" (ident "c"))) (assign (ident "c") (val (int-lit 2) (ident "color"))) (send (ident "R") (call "ord" (ident "c")))))))))))
