(cast3-file
  (interface "TypeOps"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TypeOps" (exports "TypeOps")
    (reveal "(ident "T")" (process
      (chp
        (seq (send (ident "R") (call "ord" (first (ident "color")))) (send (ident "R") (call "ord" (last (ident "color")))) (send (ident "R") (call "ord" (call "succ" (first (ident "color"))))) (send (ident "R") (call "ord" (call "pred" (last (ident "color")))))))))))
