(cast3-file
  (interface "ReplGuardInSel"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ReplGuardInSel" (exports "ReplGuardInSel")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (repl-det-guard "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1)))
                (guard (eq (ident "x") (ident "i"))
                  (send (ident "R") (ident "i"))))
                (else-guard
                  (send (ident "R") (int-lit 255))))))))))))
