(cast3-file
  (interface "EnvMultiple"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnvMultiple" (exports "EnvMultiple")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))       (env (named-env "test_zero"       (chp
        (seq (send (ident "L") (int-lit 0)) (recv-discard (ident "R"))))) (named-env "test_max"       (chp
        (seq (send (ident "L") (int-lit 255)) (recv-discard (ident "R"))))))))))
