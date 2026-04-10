(cast3-file
  (interface "OpsAnd"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsAnd" (exports "OpsAnd")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (var-decl "r" (bool-type)) (assign (ident "a") (bool-lit true)) (assign (ident "b") (bool-lit false)) (assign (ident "r") (and (ident "a") (ident "b"))) (assign (ident "r") (and (ident "a") (ident "a"))) (assign (ident "r") (and (ident "b") (ident "b"))) (assign (ident "r") (and (bool-lit true) (bool-lit true))) (send (ident "R") (ident "r"))))))))
