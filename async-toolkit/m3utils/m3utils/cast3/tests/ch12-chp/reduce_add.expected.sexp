(cast3-file
  (interface "ReduceAdd"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ReduceAdd" (exports "ReduceAdd")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 16)))) (seq (assign (array-access (ident "a") (int-lit 0)) (int-lit 1)) (assign (array-access (ident "a") (int-lit 1)) (int-lit 2)) (assign (array-access (ident "a") (int-lit 2)) (int-lit 3)) (assign (array-access (ident "a") (int-lit 3)) (int-lit 4)) (send (ident "R") (reduce-add "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (array-access (ident "a") (ident "i"))))))))))))
