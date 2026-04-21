(cast3-file
  (interface "OpsNe"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsNe" (exports "OpsNe")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "diff" (nat-sugar-type (int-lit 16))) (var-decl "r" (bool-type)) (seq (assign (ident "a") (int-lit 5)) (assign (ident "b") (int-lit 7)) (assign (ident "r") (ne (ident "a") (ident "b"))) (assign (ident "r") (ne (ident "a") (int-lit 5))) (assign (ident "r") (ne (int-lit 0) (int-lit 1))) (send (ident "R") (ident "r"))))))))))
