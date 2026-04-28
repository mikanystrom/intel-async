(cast3-file
  (interface "ReplGuardInLoop"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ReplGuardInLoop" (exports "ReplGuardInLoop")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "flags" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bool-type))) (var-decl "count" (nat-sugar-type (int-lit 8))) (seq (assign (array-access (ident "flags") (int-lit 0)) (bool-lit #t)) (assign (array-access (ident "flags") (int-lit 1)) (bool-lit #t)) (assign (array-access (ident "flags") (int-lit 2)) (bool-lit #t)) (assign (array-access (ident "flags") (int-lit 3)) (bool-lit #t)) (assign (ident "count") (int-lit 0)) (loop
          (det-sel
                (guard (lt (ident "count") (int-lit 4))
                  (sel
                (repl-det-guard "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1)))
                (guard (array-access (ident "flags") (ident "i"))
                  (seq (assign (array-access (ident "flags") (ident "i")) (bool-lit #f)) (assign (ident "count") (add (ident "count") (int-lit 1)))))))))) (print (ident "count")) (send (ident "R") (ident "count"))))))))))
