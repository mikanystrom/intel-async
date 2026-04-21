(cast3-file
  (interface "OpQualifiedField"
    (type-def "pair" (record-type
        (field "x" (nat-sugar-type (int-lit 8)))
        (field "y" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OpQualifiedField" (exports "OpQualifiedField")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "p" (field-access (ident "OpQualifiedTypes") "pair")) (seq (assign (field-access (ident "p") "x") (int-lit 10)) (assign (field-access (ident "p") "y") (int-lit 20)) (send (ident "R") (add (field-access (ident "p") "x") (field-access (ident "p") "y")))))))))))
