(cast3-file
  (interface "InferFromVar"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferFromVar" (exports "InferFromVar")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (chp-block (seq (assign (ident "a") (int-lit 42)) (assign (ident "b") (ident "a")) (send (ident "R") (ident "b"))))))))))
