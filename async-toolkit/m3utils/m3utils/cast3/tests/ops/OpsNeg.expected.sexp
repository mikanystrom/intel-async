(cast3-file
  (interface "OpsNeg"
    (type-opaque "T" (process-type
        (port "R" + (int-sugar-type (int-lit 16))))))
  (module "OpsNeg" (exports "OpsNeg")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (int-sugar-type (int-lit 16))) (var-decl "c" (int-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 42)) (assign (ident "c") (neg (ident "a"))) (assign (ident "c") (neg (int-lit 42))) (assign (ident "c") (neg (add (ident "a") (int-lit 1)))) (assign (ident "c") (neg (neg (ident "a")))) (send (ident "R") (ident "c"))))))))))
