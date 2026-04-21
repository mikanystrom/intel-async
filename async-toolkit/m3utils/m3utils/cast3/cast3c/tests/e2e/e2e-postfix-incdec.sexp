(cast3-file
  (interface "E2ePostfixIncdec"
    (type-opaque "T" (process-type)))
  (module "E2ePostfixIncdec" (exports "E2ePostfixIncdec")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "x" (nat-sugar-type (int-lit 8)) (int-lit 0)) (chp-block (seq (post-inc (ident "x")) (assert (eq (ident "x") (int-lit 1))) (post-inc (ident "x")) (assert (eq (ident "x") (int-lit 2))) (post-inc (ident "x")) (assert (eq (ident "x") (int-lit 3))) (post-dec (ident "x")) (assert (eq (ident "x") (int-lit 2))) (post-dec (ident "x")) (assert (eq (ident "x") (int-lit 1))) (print (string-lit "inc/dec ok"))))))))))
