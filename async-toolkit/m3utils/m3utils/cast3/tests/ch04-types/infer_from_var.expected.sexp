(cast3-file
  (interface "InferFromVar"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferFromVar" (exports "InferFromVar")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (seq (assign (ident "a") (int-lit 42)) (assign (ident "b") (ident "a")) (send (ident "R") (ident "b"))))))))))
