(cast3-file
  (interface "AGFull"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 9)))))
    (ghost-var "sum_total" (nat-unbounded))
    (assume "a_range" (string-lit "values on A are in [0..200]"))
    (assume "b_range" (string-lit "values on B are in [0..55]"))
    (guarantee "no_overflow" (string-lit "S = A + B for all inputs"))
    (guarantee "bounded" (string-lit "S <= 255"))
    (invariant "monotone" (string-lit "sum_total is monotonically increasing")))
  (module "AGFull" (exports "AGFull")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (seq (ghost-var-decl-init "total" (nat-unbounded) (int-lit 0)) (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "s" (nat-sugar-type (int-lit 9))) (loop
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "s" (nat-sugar-type (int-lit 9))) (seq (ghost-var-decl "total" (nat-unbounded)) (ghost-assign (ident "total") (int-lit 0)) (loop
>>>>>>> origin/csp-decomposition
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "s") (add (ident "a") (ident "b"))) (ghost-assign (ident "total") (add (ident "total") (ident "s"))) (assert (le (ident "s") (int-lit 255))) (send (ident "S") (ident "s"))))))))))))
