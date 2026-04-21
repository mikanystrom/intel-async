(cast3-file
  (interface "PackUnpack"
    (type-def "opfield" (bits-type (int-lit 6)))
    (type-def "regidx" (bits-type (int-lit 5)))
    (type-def "rtype" (record-type
        (field "op" (ident "opfield"))
        (field "rs" (ident "regidx"))
        (field "rt" (ident "regidx"))
        (field "rd" (ident "regidx"))
        (field "sa" (bits-type (int-lit 5)))
        (field "fn" (ident "opfield"))))
    (type-opaque "T" (process-type
        (port "Instr" - (bits-type (int-lit 32)))
        (port "Op" + (ident "opfield"))
        (port "Rs" + (ident "regidx")))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "instr" (bits-type (int-lit 32))) (var-decl "fields" (ident "rtype")) (seq (recv (ident "Instr") (ident "instr")) (assign (ident "fields") (unpack (ident "instr") (ident "rtype"))) (send (ident "Op") (field-access (ident "fields") "op")) (send (ident "Rs") (field-access (ident "fields") "rs"))))))))))
