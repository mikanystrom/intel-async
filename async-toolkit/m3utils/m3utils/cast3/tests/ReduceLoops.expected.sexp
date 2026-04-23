(cast3-file
  (interface "ReduceLoops"
    (const-def "N" (int-lit 8))
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Sum" + (nat-sugar-type (int-lit 32)))
        (port "Prod" + (nat-sugar-type (int-lit 32)))
        (port "AllSet" + (bool-type))
        (port "AnySet" + (bool-type))
        (port "Par" + (nat-sugar-type (int-lit 8))))))
  (module "ReduceLoops" (exports "ReduceLoops")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 7)) (nat-sugar-type (int-lit 8)))) (var-decl "b" (array-type (subrange-type (int-lit 0) (int-lit 7)) (bool-type))) (seq (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (recv (ident "In") (array-access (ident "a") (ident "i")))) (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (assign (array-access (ident "b") (ident "i")) (ne (array-access (ident "a") (ident "i")) (int-lit 0)))) (send (ident "Sum") (reduce-add "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (array-access (ident "a") (ident "i")))) (send (ident "Prod") (reduce-mul "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (array-access (ident "a") (ident "i")))) (send (ident "AllSet") (reduce-and "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (array-access (ident "b") (ident "i")))) (send (ident "AnySet") (reduce-or "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (array-access (ident "b") (ident "i")))) (send (ident "Par") (reduce-xor "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (array-access (ident "a") (ident "i"))))))))))))
