(cast3-file
  (interface "OpsLt"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsLt" (exports "OpsLt")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "r" (bool-type)) (seq (assign (ident "a") (int-lit 5)) (assign (ident "b") (int-lit 10)) (assign (ident "r") (lt (ident "a") (ident "b"))) (assign (ident "r") (lt (ident "b") (ident "a"))) (assign (ident "r") (lt (ident "a") (ident "a"))) (assign (ident "r") (lt (int-lit 0) (int-lit 1))) (send (ident "R") (ident "r"))))))))))
