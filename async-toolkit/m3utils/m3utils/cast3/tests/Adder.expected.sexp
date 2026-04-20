(cast3-file
  (interface "Adder"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 32)))
        (port "B" - (nat-sugar-type (int-lit 32)))
        (port "S" + (nat-sugar-type (int-lit 32))))))
  (interface "AdderSpec"
    (ghost-var "total" (nat-unbounded))
    (invariant "total_correct" (string-lit "total tracks the running sum of A inputs")))
  (module "Adder" (exports (ident "Adder") (ident "AdderSpec"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 32))) (var-decl "b" (nat-sugar-type (int-lit 32))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (send (ident "S") (add (ident "a") (ident "b"))))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 32))) (var-decl "b" (nat-sugar-type (int-lit 32))) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (send (ident "S") (add (ident "a") (ident "b"))))))))))))
>>>>>>> origin/csp-decomposition
