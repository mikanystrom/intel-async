(cast3-file
  (interface "FcspLoops"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspLoops" (exports "FcspLoops")
    (reveal "T" (process
      (chp
        (seq (var-decl "i" (nat-sugar-type (int-lit 32))) (var-decl "sum" (nat-sugar-type (int-lit 32))) (assign (ident "i") (int-lit 0)) (assign (ident "sum") (int-lit 0)) (loop
          (seq (assign (ident "i") (add (ident "i") (int-lit 1))) (assign (ident "sum") (add (ident "sum") (ident "i"))) (send (ident "R") (ident "sum"))))))))))
