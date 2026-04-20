(cast3-file
  (interface "ComplexExpr"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 32)))
        (port "B" - (bits-type (int-lit 32)))
        (port "R" + (bits-type (int-lit 32))))))
  (module "ComplexExpr" (exports "ComplexExpr")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 32))) (var-decl "b" (bits-type (int-lit 32))) (var-decl "r" (bits-type (int-lit 32))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "r") (bit-or (bit-and (ident "a") (hex-lit 255)) (bit-xor (ident "b") (hex-lit 240)))) (assign (ident "r") (add (ident "a") (mul (ident "b") (int-lit 2)))) (assign (ident "r") (bit-or (bit-not (bit-and (ident "a") (ident "b"))) (bit-xor (ident "a") (ident "b")))) (assign (ident "r") (bit-or (lshift (ident "a") (int-lit 8)) (rshift (ident "b") (int-lit 24)))) (assign (ident "r") (exp (add (ident "a") (int-lit 1)) (int-lit 2))) (send (ident "R") (ident "r")))))))))))
