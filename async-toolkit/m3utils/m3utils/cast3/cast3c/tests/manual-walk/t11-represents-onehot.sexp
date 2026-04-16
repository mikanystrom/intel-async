(cast3-file
  (interface "T11RepresentsOnehot"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-def "s_oh" (represents-type (named-type "state") (encoding-named "onehot")))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T11RepresentsOnehot" (exports "T11RepresentsOnehot")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "idle")) (send (ident "R") (ord (ident "s")))))))))
