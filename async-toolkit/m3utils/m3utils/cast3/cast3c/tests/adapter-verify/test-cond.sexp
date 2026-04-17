(cast3-file
  (interface "TestCond"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "TestCond" (exports "TestCond")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 42)) (send (ident "R") (cond-expr (gt (ident "x") (int-lit 10)) (ident "x") (int-lit 0)))))))))
