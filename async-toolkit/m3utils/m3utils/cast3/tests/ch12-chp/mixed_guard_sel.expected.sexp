(cast3-file
  (interface "MixedGuardSel"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "MixedGuardSel" (exports "MixedGuardSel")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (sel
                (guard (eq (ident "x") (int-lit 0))
                  (send (ident "R") (int-lit 100)))
                (repl-nondet-guard "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1)))
                (guard (eq (ident "x") (add (ident "i") (int-lit 1)))
                  (send (ident "R") (ident "i"))))
                (else-guard
                  (send (ident "R") (int-lit 255))))))))))))
