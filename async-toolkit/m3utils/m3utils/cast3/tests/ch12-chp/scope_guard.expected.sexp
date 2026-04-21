(cast3-file
  (interface "ScopeGuard"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ScopeGuard" (exports "ScopeGuard")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (bool-lit #t)
                  (chp-block (seq (var-decl "tmp" (bits-type (int-lit 8))) (seq (assign (ident "tmp") (ident "x")) (send (ident "R") (ident "tmp"))))))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))
