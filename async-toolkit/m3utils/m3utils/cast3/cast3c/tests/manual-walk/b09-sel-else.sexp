(cast3-file
  (interface "B09SelElse"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B09SelElse" (exports "B09SelElse")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (det-sel
                (guard (eq (ident "x") (int-lit 0))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))
