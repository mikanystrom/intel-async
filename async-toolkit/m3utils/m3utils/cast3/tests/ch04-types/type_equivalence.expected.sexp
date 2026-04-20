(cast3-file
  (interface "TypeEquivalence"
    (type-def "pair1" (record-type
        (field "x" (nat-sugar-type (int-lit 8)))
        (field "y" (nat-sugar-type (int-lit 8)))))
    (type-def "pair2" (record-type
        (field "x" (nat-sugar-type (int-lit 8)))
        (field "y" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TypeEquivalence" (exports "TypeEquivalence")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (ident "pair1")) (var-decl "b" (ident "pair2")) (seq (assign (field-access (ident "a") "x") (int-lit 1)) (assign (field-access (ident "a") "y") (int-lit 2)) (assign (ident "b") (ident "a")) (send (ident "R") (add (field-access (ident "b") "x") (field-access (ident "b") "y")))))))))))
