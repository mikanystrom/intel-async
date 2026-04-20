(cast3-file
  (interface "OpsPostdec"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsPostdec" (exports "OpsPostdec")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (seq (assign (ident "x") (int-lit 100)) (post-dec (ident "x")) (post-dec (ident "x")) (send (ident "R") (ident "x"))))))))))
