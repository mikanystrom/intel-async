(cast3-file
  (interface "OpsEq"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsEq" (exports "OpsEq")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "diff" (nat-sugar-type (int-lit 16))) (var-decl "r" (bool-type)) (seq (assign (ident "a") (int-lit 5)) (assign (ident "b") (int-lit 5)) (assign (ident "r") (eq (ident "a") (ident "b"))) (assign (ident "r") (eq (ident "a") (int-lit 5))) (assign (ident "r") (eq (int-lit 0) (int-lit 0))) (send (ident "R") (ident "r"))))))))))
