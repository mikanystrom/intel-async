(cast3-file
  (interface "AllArith"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 32)))
        (port "B" - (nat-sugar-type (int-lit 32)))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "AllArith" (exports "AllArith")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 32))) (var-decl "b" (nat-sugar-type (int-lit 32))) (var-decl "r" (nat-sugar-type (int-lit 32))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "r") (add (ident "a") (ident "b"))) (assign (ident "r") (sub (ident "a") (ident "b"))) (assign (ident "r") (mul (ident "a") (ident "b"))) (assign (ident "r") (div (ident "a") (ident "b"))) (assign (ident "r") (mod (ident "a") (ident "b"))) (assign (ident "r") (exp (ident "a") (int-lit 2))) (send (ident "R") (ident "r")))))))))))
