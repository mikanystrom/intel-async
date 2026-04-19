(cast3-file
  (interface "ScopeGuard"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ScopeGuard" (exports "ScopeGuard")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (gt (ident "x") (int-lit 10))
                  (seq (var-decl "tmp" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "tmp") (sub (ident "x") (int-lit 10))) (send (ident "R") (ident "tmp"))))))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))
