(cast3-file
  (interface "E2eGhostVar"
    (type-opaque "T" (process-type)))
  (module "E2eGhostVar" (exports "E2eGhostVar")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "count" (nat-unbounded)) (ghost-assign (ident "count") (int-lit 0)) (ghost-assign (ident "count") (add (ident "count") (int-lit 1))) (ghost-assign (ident "count") (add (ident "count") (int-lit 1))) (ghost-assign (ident "count") (add (ident "count") (int-lit 1))) (print (int-lit 42))))))))
