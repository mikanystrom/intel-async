(cast3-file
  (interface "BitsNat"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "BitsNat" (exports "BitsNat")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
>>>>>>> origin/csp-decomposition
