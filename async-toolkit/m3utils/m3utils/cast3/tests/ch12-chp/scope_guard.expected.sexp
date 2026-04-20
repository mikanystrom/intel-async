(cast3-file
  (interface "ScopeGuard"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ScopeGuard" (exports "ScopeGuard")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (gt (ident "x") (int-lit 10))
                  (chp-block (seq (var-decl "tmp" (bits-type (int-lit 8))) (seq (assign (ident "tmp") (sub (ident "x") (int-lit 10))) (send (ident "R") (ident "tmp"))))))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))
