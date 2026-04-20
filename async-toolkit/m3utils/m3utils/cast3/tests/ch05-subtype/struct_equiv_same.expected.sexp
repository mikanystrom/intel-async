(cast3-file
  (interface "StructEquivSame"
    (type-def "point_a" (record-type
        (field "x" (nat-sugar-type (int-lit 16)))
        (field "y" (nat-sugar-type (int-lit 16)))))
    (type-def "point_b" (record-type
        (field "x" (nat-sugar-type (int-lit 16)))
        (field "y" (nat-sugar-type (int-lit 16)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "StructEquivSame" (exports "StructEquivSame")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (ident "point_a")) (var-decl "b" (ident "point_b")) (seq (assign (field-access (ident "a") "x") (int-lit 10)) (assign (field-access (ident "a") "y") (int-lit 20)) (assign (ident "b") (ident "a")) (send (ident "R") (add (field-access (ident "b") "x") (field-access (ident "b") "y")))))))))))
