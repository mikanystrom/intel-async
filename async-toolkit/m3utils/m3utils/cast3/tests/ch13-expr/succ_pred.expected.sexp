(cast3-file
  (interface "SuccPred"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "SuccPred" (exports "SuccPred")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (chp-block (seq (assign (ident "c") (first (named-type "color"))) (assign (ident "c") (succ (ident "c"))) (assign (ident "c") (succ (ident "c"))) (assign (ident "c") (pred (ident "c"))) (send (ident "R") (ord (ident "c")))))))))))
