(cast3-file
  (interface "QualFieldChain"
    (type-def "header" (record-type
        (field "opcode" (bits-type (int-lit 6)))
        (field "funct" (bits-type (int-lit 6)))))
    (type-opaque "T" (process-type
        (port "L" - (named-type "header"))
        (port "R" + (bits-type (int-lit 6))))))
  (module "QualFieldChain" (exports "QualFieldChain")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "h" (named-type "header")) (chp-block (loop
          (seq (recv (ident "L") (ident "h")) (send (ident "R") (field-access (ident "h") "opcode")))))))))))
