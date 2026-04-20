(cast3-file
  (interface "SuccPred"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "SuccPred" (exports "SuccPred")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (seq (assign (ident "c") (first (ident "color"))) (assign (ident "c") (call "succ" (ident "c"))) (assign (ident "c") (call "succ" (ident "c"))) (assign (ident "c") (call "pred" (ident "c"))) (send (ident "R") (call "ord" (ident "c")))))))))))
