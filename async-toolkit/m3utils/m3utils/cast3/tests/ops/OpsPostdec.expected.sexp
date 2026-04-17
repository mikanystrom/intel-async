(cast3-file
  (interface "OpsPostdec"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsPostdec" (exports "OpsPostdec")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (assign (ident "x") (int-lit 100)) (assign (ident "x") (post-dec (ident "x"))) (assign (ident "x") (post-dec (ident "x"))) (send (ident "R") (ident "x"))))))))
