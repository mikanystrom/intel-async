(cast3-file
  (interface "CountedLoop"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "CountedLoop" (exports "CountedLoop")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "sum" (nat-sugar-type (int-lit 8)) (int-lit 0)) (chp-block (seq (elab-loop "i" (range (int-lit 0) (sub (int-lit 10) (int-lit 1))) (assign (ident "sum") (add (ident "sum") (int-lit 1)))) (send (ident "R") (ident "sum"))))))))))
