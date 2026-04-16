(cast3-file
  (interface "F05Bool"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 1))))))
  (module "F05Bool" (exports "F05Bool")
    (reveal "T" (process
      (chp
        (seq (var-decl "b" (bool-type)) (var-decl "x" (bits-type (int-lit 1))) (assign (ident "b") (bool-lit #t)) (sel
                (guard (ident "b")
                  (assign (ident "x") (int-lit 1)))
                (else-guard
                  (assign (ident "x") (int-lit 0)))) (send (ident "R") (ident "x"))))))))
