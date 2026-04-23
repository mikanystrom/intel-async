(cast3-file
  (interface "ReduceXor"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReduceXor" (exports "ReduceXor")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8)))) (seq (assign (array-access (ident "a") (int-lit 0)) (hex-lit 170)) (assign (array-access (ident "a") (int-lit 1)) (hex-lit 85)) (assign (array-access (ident "a") (int-lit 2)) (hex-lit 255)) (assign (array-access (ident "a") (int-lit 3)) (hex-lit 0)) (send (ident "R") (reduce-xor "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (array-access (ident "a") (ident "i"))))))))))))
