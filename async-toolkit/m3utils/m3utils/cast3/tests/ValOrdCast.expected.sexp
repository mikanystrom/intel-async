(cast3-file
  (interface "ValOrdCast"
    (type-def "raw_addr" (nat-sugar-type (int-lit 32)))
    (type-def "virt_addr" (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "R" - (named-type "raw_addr"))
        (port "V" + (named-type "virt_addr")))))
  (module "ValOrdCast" (exports "ValOrdCast")
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (named-type "raw_addr")) (var-decl "v" (named-type "virt_addr")) (loop
          (seq (recv (ident "R") (ident "r")) (assign (ident "v") (val (ord (ident "r")) (named-type "virt_addr"))) (send (ident "V") (ident "v"))))))))))
