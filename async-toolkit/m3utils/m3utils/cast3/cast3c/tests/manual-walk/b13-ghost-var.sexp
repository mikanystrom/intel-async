(cast3-file
  (interface "B13GhostVar"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "B13GhostVar" (exports "B13GhostVar")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "total" (nat-unbounded)) (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (ghost-assign (ident "total") (add (ident "total") (ident "x")))))))))
