(cast3-file
  (interface "T13RepresentsExplicit"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-def "s_cust" (represents-type (named-type "state") (encoding-explicit ("idle" 0) ("busy" 1) ("done" 3))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T13RepresentsExplicit" (exports "T13RepresentsExplicit")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "idle")) (send (ident "R") (ord (ident "s")))))))))
