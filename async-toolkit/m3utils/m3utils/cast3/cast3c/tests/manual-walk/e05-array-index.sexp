(cast3-file
  (interface "E05ArrayIndex"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E05ArrayIndex" (exports "E05ArrayIndex")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (array-type (int-lit 0) (int-lit 3) (nat-sugar-type (int-lit 8)))) (assign (array-access (ident "a") (int-lit 2)) (int-lit 42)) (send (ident "R") (array-access (ident "a") (int-lit 2)))))))))
