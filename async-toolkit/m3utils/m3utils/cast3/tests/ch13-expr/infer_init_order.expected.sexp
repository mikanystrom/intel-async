(cast3-file
  (interface "InferInitOrder"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferInitOrder" (exports "InferInitOrder")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (assign (ident "x") (int-lit 10)) (assign (ident "y") (add (ident "x") (int-lit 1))) (send (ident "R") (ident "y"))))))))))
