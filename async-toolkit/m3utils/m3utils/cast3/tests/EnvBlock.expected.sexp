(cast3-file
  (interface "EnvBlock"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 1))))))))       (env (named-env "count_test"       (chp
        (chp-block (seq (var-decl "i" (nat-sugar-type (int-lit 8))) (seq (assign (ident "i") (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (int-lit 10))
                  (seq (send (ident "L") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1)))))
                (guard (eq (ident "i") (int-lit 10))
                  (send (ident "L") (int-lit 42)))))))))) (named-env "zero_test"       (chp
        (send (ident "L") (int-lit 0)))))))))
