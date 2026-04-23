(cast3-file
  (interface "ReduceAnd"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceAnd" (exports "ReduceAnd")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8)))) (seq (assign (array-access (ident "a") (int-lit 0)) (hex-lit 255)) (assign (array-access (ident "a") (int-lit 1)) (hex-lit 15)) (assign (array-access (ident "a") (int-lit 2)) (hex-lit 240)) (assign (array-access (ident "a") (int-lit 3)) (hex-lit 85)) (send (ident "R") (reduce-and "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (array-access (ident "a") (ident "i"))))))))))))
