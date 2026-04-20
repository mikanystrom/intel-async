(cast3-file
  (interface "ContractGuarantee"
    (type-opaque "T" (process-type
        (port "Count" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "n" (nat-unbounded))
    (guarantee "monotone" (ge (ident "n") (int-lit 0))))
  (module "ContractGuarantee" (exports "ContractGuarantee")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (seq (ghost-assign (ident "n") (int-lit 0)) (chp-block (seq (var-decl-init "i" (nat-sugar-type (int-lit 8)) (int-lit 0)) (loop
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "i" (nat-sugar-type (int-lit 8))) (seq (ghost-assign (ident "n") (int-lit 0)) (assign (ident "i") (int-lit 0)) (loop
>>>>>>> origin/csp-decomposition
          (sel
                (guard (lt (ident "i") (int-lit 10))
                  (seq (ghost-assign (ident "n") (add (ident "n") (int-lit 1))) (send (ident "Count") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1)))))))))))))))
