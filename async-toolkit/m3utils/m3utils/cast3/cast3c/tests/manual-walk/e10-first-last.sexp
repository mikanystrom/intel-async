(cast3-file
  (interface "E10FirstLast"
    (type-def "state" (enum-type "a" "b" "c"))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E10FirstLast" (exports "E10FirstLast")
    (reveal "T" (process
      (chp
        (seq (send (ident "R") (ord (first (named-type "state")))) (send (ident "R") (ord (last (named-type "state"))))))))))
