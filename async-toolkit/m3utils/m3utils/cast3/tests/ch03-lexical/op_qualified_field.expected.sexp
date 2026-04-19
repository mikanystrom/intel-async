(cast3-file
  (interface "OpQualifiedTypes"
    (type-def "pair" (record-type
        (field "x" (nat-sugar-type (int-lit 8)))
        (field "y" (nat-sugar-type (int-lit 8))))))
  (module "OpQualifiedField" (exports "OpQualifiedField")
    (import "OpQualifiedTypes")
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (reveal "T" (process
      (chp
        (seq (var-decl "p" (qualified-type "OpQualifiedTypes" "pair")) (assign (field-access (ident "p") "x") (int-lit 10)) (assign (field-access (ident "p") "y") (int-lit 20)) (send (ident "R") (add (field-access (ident "p") "x") (field-access (ident "p") "y")))))))))
