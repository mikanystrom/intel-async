(cast3-file
  (interface "AllLogical"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 16)))
        (port "B" - (bits-type (int-lit 16)))
        (port "R" + (bits-type (int-lit 16))))))
  (module "AllLogical" (exports "AllLogical")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (bits-type (int-lit 16))) (var-decl "r" (bits-type (int-lit 16))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "r") (bit-and (ident "a") (ident "b"))) (assign (ident "r") (bit-or (ident "a") (ident "b"))) (assign (ident "r") (bit-xor (ident "a") (ident "b"))) (assign (ident "r") (bit-not (ident "a"))) (assign (ident "r") (lshift (ident "a") (int-lit 4))) (assign (ident "r") (rshift (ident "a") (int-lit 4))) (send (ident "R") (ident "r")))))))))))
