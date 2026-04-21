(cast3-file
  (interface "OpsMul"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "OpsMul" (exports "OpsMul")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 32))) (var-decl "b" (nat-sugar-type (int-lit 32))) (var-decl "c" (nat-sugar-type (int-lit 32))) (seq (assign (ident "a") (int-lit 7)) (assign (ident "b") (int-lit 11)) (assign (ident "c") (mul (ident "a") (ident "b"))) (assign (ident "c") (mul (ident "c") (int-lit 1))) (assign (ident "c") (mul (ident "c") (int-lit 0))) (assign (ident "c") (mul (int-lit 2) (int-lit 3))) (send (ident "R") (ident "c"))))))))))
