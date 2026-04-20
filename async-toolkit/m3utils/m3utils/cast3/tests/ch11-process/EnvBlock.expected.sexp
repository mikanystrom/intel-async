(cast3-file
  (interface "EnvBlock"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (mul (ident "x") (int-lit 2))))))))       (env (named-env "test_double"       (chp
        (seq (send (ident "L") (int-lit 5)) (chp-block (seq (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "R") (ident "y")) (assert (eq (ident "y") (int-lit 10))))))))))))))
