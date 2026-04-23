(cast3-file
  (interface "ClosureTest"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "ClosureTest" (exports "ClosureTest")
    (func-def "add_bias"
      (formals (formal "x" - (nat-sugar-type (int-lit 16))) (formal "bias" - (nat-sugar-type (int-lit 16))))
      (nat-sugar-type (int-lit 16))
      (assign (ident "add_bias") (add (ident "x") (ident "bias"))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "bias" (nat-sugar-type (int-lit 16))) (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (seq (assign (ident "bias") (int-lit 100)) (assign (ident "a") (call "add_bias" (int-lit 42) (ident "bias"))) (assert (eq (ident "a") (int-lit 142)) (string-lit "42 + 100 = 142")) (assign (ident "bias") (int-lit 200)) (assign (ident "b") (call "add_bias" (int-lit 42) (ident "bias"))) (assert (eq (ident "b") (int-lit 242)) (string-lit "42 + 200 = 242")) (print (ident "a")) (print (ident "b")) (send (ident "R") (ident "b"))))))))))
