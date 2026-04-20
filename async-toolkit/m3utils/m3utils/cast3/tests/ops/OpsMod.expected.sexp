(cast3-file
  (interface "OpsMod"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsMod" (exports "OpsMod")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "c" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 100)) (assign (ident "b") (int-lit 7)) (assign (ident "c") (mod (ident "a") (ident "b"))) (assign (ident "c") (mod (int-lit 0) (int-lit 5))) (assign (ident "c") (mod (int-lit 5) (int-lit 1))) (assign (ident "c") (mod (int-lit 17) (int-lit 5))) (send (ident "R") (ident "c"))))))))))
