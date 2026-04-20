(cast3-file
  (interface "AssertParens"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssertParens" (exports "AssertParens")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (assert (le (ident "x") (int-lit 255))) (assert (ge (ident "x") (int-lit 0))) (assert (eq (ident "x") (ident "x"))) (send (ident "R") (ident "x")))))))))))
