(cast3-file
  (interface "OpsSub"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsSub" (exports "OpsSub")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "c" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 100)) (assign (ident "b") (int-lit 30)) (assign (ident "c") (sub (ident "a") (ident "b"))) (assign (ident "c") (sub (ident "c") (int-lit 0))) (assign (ident "c") (sub (int-lit 200) (ident "c"))) (send (ident "R") (ident "c"))))))))))
