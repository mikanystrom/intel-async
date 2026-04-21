(cast3-file
  (interface "OpsAdd"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsAdd" (exports "OpsAdd")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "c" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 5)) (assign (ident "b") (int-lit 3)) (assign (ident "c") (add (ident "a") (ident "b"))) (assign (ident "c") (add (ident "c") (int-lit 0))) (assign (ident "c") (add (ident "c") (int-lit 100))) (assign (ident "c") (add (int-lit 0) (ident "c"))) (send (ident "R") (ident "c"))))))))))
