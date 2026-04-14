(cast3-file
  (interface "OpsOr"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsOr" (exports "OpsOr")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (var-decl "r" (bool-type)) (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (assign (ident "r") (|| (ident "a") (ident "b"))) (assign (ident "r") (|| (ident "a") (ident "a"))) (assign (ident "r") (|| (ident "b") (ident "b"))) (assign (ident "r") (|| (bool-lit #f) (bool-lit #f))) (send (ident "R") (ident "r"))))))))
