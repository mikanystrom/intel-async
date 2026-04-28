(cast3-file
  (interface "NestedReplMulti"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NestedReplMulti" (exports "NestedReplMulti")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 2)) (nat-sugar-type (int-lit 8)))) (var-decl "done" (bool-type)) (seq (assign (array-access (ident "a") (int-lit 0)) (int-lit 3)) (assign (array-access (ident "a") (int-lit 1)) (int-lit 2)) (assign (array-access (ident "a") (int-lit 2)) (int-lit 1)) (assign (ident "done") (bool-lit #f)) (loop
          (sel
                (repl-det-guard "i" (range (int-lit 0) (sub (int-lit 3) (int-lit 1)))
                (guard (gt (array-access (ident "a") (ident "i")) (int-lit 0))
                  (assign (array-access (ident "a") (ident "i")) (sub (array-access (ident "a") (ident "i")) (int-lit 1)))))
                (guard (bit-not (ident "done"))
                  (assign (ident "done") (bit-and (bit-and (eq (array-access (ident "a") (int-lit 0)) (int-lit 0)) (eq (array-access (ident "a") (int-lit 1)) (int-lit 0))) (eq (array-access (ident "a") (int-lit 2)) (int-lit 0))))))) (print (array-access (ident "a") (int-lit 0))) (print (array-access (ident "a") (int-lit 1))) (print (array-access (ident "a") (int-lit 2))) (send (ident "R") (int-lit 0))))))))))
