(cast3-file
  (interface "E12OrdVal"
    (type-def "state" (enum-type "a" "b" "c"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E12OrdVal" (exports "E12OrdVal")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (val (int-lit 1) (named-type "state"))) (send (ident "R") (ord (ident "s")))))))))
