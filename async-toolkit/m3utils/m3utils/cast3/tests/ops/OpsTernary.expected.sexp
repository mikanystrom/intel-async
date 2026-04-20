(cast3-file
  (interface "OpsTernary"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsTernary" (exports "OpsTernary")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (var-decl "y" (nat-sugar-type (int-lit 16))) (var-decl "r" (nat-sugar-type (int-lit 16))) (seq (assign (ident "x") (int-lit 5)) (assign (ident "y") (int-lit 10)) (det-sel
                (guard (gt (ident "x") (ident "y"))
                  (assign (ident "r") (ident "x")))
                (else-guard
                  (assign (ident "r") (ident "y")))) (send (ident "R") (ident "r"))))))))))
