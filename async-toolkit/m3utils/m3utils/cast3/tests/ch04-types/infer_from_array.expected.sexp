(cast3-file
  (interface "InferFromArray"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "InferFromArray" (exports "InferFromArray")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (bits-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8)))) (var-decl "x" (bits-type (int-lit 8))) (seq (assign (array-access (ident "a") (int-lit 0)) (int-lit 99)) (assign (ident "x") (array-access (ident "a") (int-lit 0))) (send (ident "R") (ident "x"))))))))))
