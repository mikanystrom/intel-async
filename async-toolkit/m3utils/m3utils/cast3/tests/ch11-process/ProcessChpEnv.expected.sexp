(cast3-file
  (interface "ProcessChpEnv"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessChpEnv" (exports "ProcessChpEnv")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 1))))))))       (env (named-env "driver"       (chp
        (chp-block (seq (var-decl-init "i" (nat-sugar-type (int-lit 8)) (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (int-lit 5))
                  (seq (send (ident "L") (ident "i")) (recv-discard (ident "R")) (assign (ident "i") (add (ident "i") (int-lit 1))))))))))))))))
