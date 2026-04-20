(cast3-file
  (interface "ContractExpr"
    (ghost-var "input_count" (nat-sugar-type (int-lit 32)))
    (ghost-var "output_count" (nat-sugar-type (int-lit 32)))
    (assume "legacy_doc" (string-lit "input_count never decreases"))
    (assume "nonneg" (ge (ident "input_count") (int-lit 0)))
    (guarantee "rate" (le (ident "output_count") (ident "input_count")))
    (invariant "matched" (eq (ident "input_count") (ident "output_count")))
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "ContractExpr" (exports "ContractExpr")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "In") (ident "x")) (send (ident "Out") (ident "x")))))))))))
