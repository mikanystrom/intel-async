(cast3-file
  (interface "ContractAssume"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "n" (nat-unbounded))
    (assume "positive_input" (gt (ident "n") (int-lit 0))))
  (module "ContractAssume" (exports "ContractAssume")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
