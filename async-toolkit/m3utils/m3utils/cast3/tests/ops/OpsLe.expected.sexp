(cast3-file
  (interface "OpsLe"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsLe" (exports "OpsLe")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "r" (bool-type)) (seq (assign (ident "a") (int-lit 5)) (assign (ident "b") (int-lit 10)) (assign (ident "r") (le (ident "a") (ident "b"))) (assign (ident "r") (le (ident "b") (ident "a"))) (assign (ident "r") (le (ident "a") (ident "a"))) (assign (ident "r") (le (int-lit 5) (int-lit 5))) (send (ident "R") (ident "r"))))))))))
