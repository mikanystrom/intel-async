(cast3-file
  (interface "S05EnvBlock"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "S05EnvBlock" (exports "S05EnvBlock")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))       (env (named-env "test_basic"       (chp
        (seq (var-decl "i" (nat-sugar-type (int-lit 8))) (assign (ident "i") (int-lit 0)) (loop
          (seq (send (ident "L") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1)))))))))))))
