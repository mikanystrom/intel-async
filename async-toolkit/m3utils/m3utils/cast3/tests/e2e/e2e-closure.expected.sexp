(cast3-file
  (interface "ClosureTest"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "ClosureTest" (exports "ClosureTest")
    (reveal "T" (process
      (chp
        (seq (var-decl "bias" (nat-sugar-type (int-lit 16))) (assign (ident "bias") (int-lit 100)) (chp-proc-def "add_bias" (formals (formal "x" - (nat-sugar-type (int-lit 16)))) (nat-sugar-type (int-lit 16)) (assign (ident "add_bias") (add (ident "x") (ident "bias")))) (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (assign (ident "a") (call (ident "add_bias") (int-lit 42))) (assert (eq (ident "a") (int-lit 142)) (string-lit "42 + 100 = 142")) (assign (ident "bias") (int-lit 200)) (var-decl "b" (nat-sugar-type (int-lit 16))) (assign (ident "b") (call (ident "add_bias") (int-lit 42))) (assert (eq (ident "b") (int-lit 242)) (string-lit "42 + 200 = 242")) (print (ident "a")) (print (ident "b")) (send (ident "R") (ident "b"))))))))))
