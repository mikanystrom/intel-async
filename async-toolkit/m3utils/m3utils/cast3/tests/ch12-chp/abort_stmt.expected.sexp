(cast3-file
  (interface "AbortStmt"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AbortStmt" (exports "AbortStmt")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (eq (ident "x") (int-lit 0))
                  (abort))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))
