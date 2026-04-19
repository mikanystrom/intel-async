(cast3-file
  (interface "GhostVar"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "GhostVar" (exports "GhostVar")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "count" (nat-unbounded)) (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (ghost-assign (ident "count") (int-lit 0)) (recv (ident "L") (ident "x")) (ghost-assign (ident "count") (add (ident "count") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
