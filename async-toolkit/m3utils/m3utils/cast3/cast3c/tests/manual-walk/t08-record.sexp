(cast3-file
  (interface "T08Record"
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (int-lit 8)))
        (field "b" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T08Record" (exports "T08Record")
    (reveal "T" (process
      (chp
        (seq (var-decl "p" (named-type "pair")) (assign (field-access (ident "p") "a") (int-lit 1)) (assign (field-access (ident "p") "b") (int-lit 2)) (send (ident "R") (add (field-access (ident "p") "a") (field-access (ident "p") "b")))))))))
