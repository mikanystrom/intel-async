(cast3-file
  (interface "T12RepresentsGray"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-def "s_gray" (represents-type (named-type "state") (encoding-named "gray")))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T12RepresentsGray" (exports "T12RepresentsGray")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (assign (ident "s") (ident "idle")) (send (ident "R") (ord (ident "s")))))))))
