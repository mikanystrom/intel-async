(cast3-file
  (interface "T10RepresentsOrd"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-def "s_ord" (represents-type (named-type "state") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T10RepresentsOrd" (exports "T10RepresentsOrd")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "idle")) (send (ident "R") (ord (ident "s")))))))))
