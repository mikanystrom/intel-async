(cast3-file
  (interface "ValOrdCast"
    (type-def "raw_addr" (nat-sugar-type (int-lit 32)))
    (type-def "virt_addr" (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "R" - (ident "raw_addr"))
        (port "V" + (ident "virt_addr")))))
  (module "ValOrdCast" (exports "ValOrdCast")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "r" (ident "raw_addr")) (var-decl "v" (ident "virt_addr")) (loop
          (seq (recv (ident "R") (ident "r")) (assign (ident "v") (val (call "ord" (ident "r")) (ident "virt_addr"))) (send (ident "V") (ident "v")))))))))))
