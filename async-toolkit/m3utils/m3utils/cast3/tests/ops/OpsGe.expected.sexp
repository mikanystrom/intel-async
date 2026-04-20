(cast3-file
  (interface "OpsGe"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsGe" (exports "OpsGe")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "r" (bool-type)) (seq (assign (ident "a") (int-lit 10)) (assign (ident "b") (int-lit 5)) (assign (ident "r") (ge (ident "a") (ident "b"))) (assign (ident "r") (ge (ident "b") (ident "a"))) (assign (ident "r") (ge (ident "a") (ident "a"))) (send (ident "R") (ident "r"))))))))))
