(cast3-file
  (interface "AssignRecordSame"
    (type-def "pair" (record-type
        (field "a" (nat-sugar-type (int-lit 8)))
        (field "b" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssignRecordSame" (exports "AssignRecordSame")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "p" (ident "pair")) (var-decl "q" (ident "pair")) (seq (assign (field-access (ident "p") "a") (int-lit 1)) (assign (field-access (ident "p") "b") (int-lit 2)) (assign (ident "q") (ident "p")) (send (ident "R") (add (field-access (ident "q") "a") (field-access (ident "q") "b")))))))))))
