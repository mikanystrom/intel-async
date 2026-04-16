(cast3-file
  (interface "F11DetSelElse"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F11DetSelElse" (exports "F11DetSelElse")
    (reveal "T" (process
      (chp
        (seq (var-decl "n" (bits-type (int-lit 8))) (var-decl "r" (bits-type (int-lit 8))) (assign (ident "n") (int-lit 3)) (det-sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "r") (int-lit 160)))
                (guard (eq (ident "n") (int-lit 1))
                  (assign (ident "r") (int-lit 161)))
                (guard (eq (ident "n") (int-lit 2))
                  (assign (ident "r") (int-lit 162)))
                (else-guard
                  (assign (ident "r") (int-lit 255)))) (send (ident "R") (ident "r"))))))))
