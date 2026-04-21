(cast3-file
  (interface "InferArithInt"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "InferArithInt" (exports "InferArithInt")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 16))) (seq (assign (ident "a") (int-lit 200)) (assign (ident "b") (add (ident "a") (ident "a"))) (send (ident "R") (ident "b"))))))))))
