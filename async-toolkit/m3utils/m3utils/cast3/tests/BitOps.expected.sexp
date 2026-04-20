(cast3-file
  (interface "BitOps"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 32)))
        (port "R" + (bits-type (int-lit 32))))))
  (module "BitOps" (exports "BitOps")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 32))) (var-decl "hi" (bits-type (int-lit 16))) (var-decl "lo" (bits-type (int-lit 16))) (var-decl "swapped" (bits-type (int-lit 32))) (loop
          (seq (recv (ident "L") (ident "x")) (assign (ident "hi") (bit-range (ident "x") (int-lit 31) (int-lit 16))) (assign (ident "lo") (bit-range (ident "x") (int-lit 15) (int-lit 0))) (assign (ident "swapped") (bit-or (lshift (ident "lo") (int-lit 16)) (ident "hi"))) (send (ident "R") (bit-xor (ident "swapped") (hex-lit 3735928559))))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (int-lit 32))) (var-decl "hi" (bits-type (int-lit 16))) (var-decl "lo" (bits-type (int-lit 16))) (var-decl "swapped" (bits-type (int-lit 32))) (seq (recv (ident "L") (ident "x")) (assign (ident "hi") (bit-range (ident "x") (int-lit 31) (int-lit 16))) (assign (ident "lo") (bit-range (ident "x") (int-lit 15) (int-lit 0))) (assign (ident "swapped") (bit-or (lshift (ident "lo") (int-lit 16)) (ident "hi"))) (send (ident "R") (bit-xor (ident "swapped") (hex-lit 3735928559))))))))))))
>>>>>>> origin/csp-decomposition
