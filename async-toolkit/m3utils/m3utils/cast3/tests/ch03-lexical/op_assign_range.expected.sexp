(cast3-file
  (interface "OpAssignRange"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OpAssignRange" (exports "OpAssignRange")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (eq (ident "x") (int-lit 0))
                  (send (ident "R") (ident "x")))
                (else-guard
                  (seq (assign (ident "x") (sub (ident "x") (int-lit 1))) (send (ident "R") (ident "x")))))))))))))
