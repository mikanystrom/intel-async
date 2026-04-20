(cast3-file
  (interface "ContractAll"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "total" (nat-unbounded))
    (ghost-var "count" (nat-unbounded))
    (assume "nonneg_input" (ge (ident "total") (int-lit 0)))
    (guarantee "output_valid" (ge (ident "count") (int-lit 0)))
    (invariant "consistency" (ge (ident "total") (ident "count"))))
  (module "ContractAll" (exports "ContractAll")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (ghost-assign (ident "total") (int-lit 0)) (ghost-assign (ident "count") (int-lit 0)) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "total") (add (ident "total") (ident "x"))) (ghost-assign (ident "count") (add (ident "count") (int-lit 1))) (send (ident "R") (ident "x"))))))))))))
