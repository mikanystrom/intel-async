(cast3-file
  (interface "OpsGt"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsGt" (exports "OpsGt")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "r" (bool-type)) (seq (assign (ident "a") (int-lit 10)) (assign (ident "b") (int-lit 5)) (assign (ident "r") (gt (ident "a") (ident "b"))) (assign (ident "r") (gt (ident "b") (ident "a"))) (assign (ident "r") (gt (ident "a") (ident "a"))) (send (ident "R") (ident "r"))))))))))
