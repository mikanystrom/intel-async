(cast3-file
  (interface "TypeOps"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TypeOps" (exports "TypeOps")
    (reveal "T" (process
      (chp
        (seq (send (ident "R") (ord (first (named-type "color")))) (send (ident "R") (ord (last (named-type "color")))) (send (ident "R") (ord (succ (first (named-type "color"))))) (send (ident "R") (ord (pred (last (named-type "color")))))))))))
