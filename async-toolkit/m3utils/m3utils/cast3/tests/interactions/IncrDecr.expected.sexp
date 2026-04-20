(cast3-file
  (interface "IncrDecr"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "IncrDecr" (exports "IncrDecr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "x" (nat-sugar-type (int-lit 8)) (int-lit 5)) (seq (post-inc (ident "x")) (send (ident "R") (ident "x")) (post-dec (ident "x")) (send (ident "R") (ident "x"))))))))))
