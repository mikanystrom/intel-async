(cast3-file
  (interface "OpsAnd"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsAnd" (exports "OpsAnd")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (var-decl "r" (bool-type)) (seq (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (assign (ident "r") (&& (ident "a") (ident "b"))) (assign (ident "r") (&& (ident "a") (ident "a"))) (assign (ident "r") (&& (ident "b") (ident "b"))) (assign (ident "r") (&& (bool-lit #t) (bool-lit #t))) (send (ident "R") (ident "r"))))))))))
