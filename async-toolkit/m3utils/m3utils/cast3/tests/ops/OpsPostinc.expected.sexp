(cast3-file
  (interface "OpsPostinc"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "OpsPostinc" (exports "OpsPostinc")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (assign (ident "x") (int-lit 5)) (post-inc (ident "x")) (post-inc (ident "x")) (send (ident "R") (ident "x"))))))))
