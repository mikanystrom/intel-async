(cast3-file
  (interface "AddrTypes"
    (type-branded "raw_addr" (nat-sugar-type (int-lit 32)))
    (type-branded "virt_addr" (nat-sugar-type (int-lit 32)))
    (type-opaque "T"
      (process-type
        (port "R" - (named-type "raw_addr"))
        (port "V" + (named-type "virt_addr")))))
  (module "AddrTypes" (exports "AddrTypes")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "r" (named-type "raw_addr"))
            (recv (ident "R") (ident "r"))
            (send (ident "V") (val (ord (ident "r")) (named-type "virt_addr"))))))))))
