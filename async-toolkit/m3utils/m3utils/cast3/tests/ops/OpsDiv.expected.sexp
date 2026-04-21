(cast3-file
  (interface "OpsDiv"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsDiv" (exports "OpsDiv")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "c" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 100)) (assign (ident "b") (int-lit 7)) (assign (ident "c") (div (ident "a") (ident "b"))) (assign (ident "c") (div (ident "c") (int-lit 1))) (assign (ident "c") (div (int-lit 1000) (int-lit 10))) (send (ident "R") (ident "c"))))))))))
