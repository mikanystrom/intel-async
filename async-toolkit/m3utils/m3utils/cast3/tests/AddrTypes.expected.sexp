(cast3-file
  (interface "AddrTypes"
    (type-def "raw_addr" (nat-sugar-type (int-lit 32)))
    (type-def "virt_addr" (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "R" - (ident "raw_addr"))
        (port "V" + (ident "virt_addr")))))
  (module "AddrTypes" (exports "AddrTypes")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "r" (ident "raw_addr")) (loop
          (seq (recv (ident "R") (ident "r")) (send (ident "V") (val (call "ord" (ident "r")) (ident "virt_addr"))))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "r" (ident "raw_addr")) (seq (recv (ident "R") (ident "r")) (send (ident "V") (val (call "ord" (ident "r")) (ident "virt_addr"))))))))))))
>>>>>>> origin/csp-decomposition
