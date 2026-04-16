(cast3-file
  (interface "E13RepAbstract"
    (type-def "state" (enum-type "a" "b" "c"))
    (type-def "s_oh" (represents-type (named-type "state") (encoding-named "onehot")))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E13RepAbstract" (exports "E13RepAbstract")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "a")) (send (ident "R") (ord (abstract (rep (ident "s") (named-type "s_oh")))))))))))
