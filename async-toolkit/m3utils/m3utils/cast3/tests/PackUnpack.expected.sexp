(cast3-file
  (interface "PackUnpack"
    (type-def "opfield" (bits-type (int-lit 6)))
    (type-def "regidx" (bits-type (int-lit 5)))
    (type-def "rtype" (record-type
        (field "op" (named-type "opfield"))
        (field "rs" (named-type "regidx"))
        (field "rt" (named-type "regidx"))
        (field "rd" (named-type "regidx"))
        (field "sa" (bits-type (int-lit 5)))
        (field "fn" (named-type "opfield"))))
    (type-opaque "T" (process-type
        (port "Instr" - (bits-type (int-lit 32)))
        (port "Op" + (named-type "opfield"))
        (port "Rs" + (named-type "regidx")))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal "T" (process
      (chp
        (seq (var-decl "instr" (bits-type (int-lit 32))) (var-decl "fields" (named-type "rtype")) (chp-block (seq (recv (ident "Instr") (ident "instr")) (assign (ident "fields") (unpack (ident "instr"))) (send (ident "Op") (field-access (ident "fields") "op")) (send (ident "Rs") (field-access (ident "fields") "rs"))))))))))
