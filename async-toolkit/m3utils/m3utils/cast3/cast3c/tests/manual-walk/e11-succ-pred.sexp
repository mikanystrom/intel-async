(cast3-file
  (interface "E11SuccPred"
    (type-def "state" (enum-type "a" "b" "c"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E11SuccPred" (exports "E11SuccPred")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "a")) (send (ident "R") (ord (succ (ident "s")))) (send (ident "R") (ord (pred (succ (ident "s")))))))))))
