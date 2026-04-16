(cast3-file
  (interface "E04FieldAccess"
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (int-lit 8)))
        (field "b" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E04FieldAccess" (exports "E04FieldAccess")
    (reveal "T" (process
      (chp
        (seq (var-decl "p" (named-type "pair")) (assign (field-access (ident "p") "a") (int-lit 42)) (send (ident "R") (field-access (ident "p") "a"))))))))
