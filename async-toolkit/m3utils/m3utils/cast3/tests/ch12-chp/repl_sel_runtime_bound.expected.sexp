(cast3-file
  (interface "ReplSelRuntimeBound"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ReplSelRuntimeBound" (exports "ReplSelRuntimeBound")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (assign (ident "n") (int-lit 4)) (assign (ident "x") (int-lit 2)) (repl-sel "i" (range (int-lit 0) (sub (ident "n") (int-lit 1)))
                (guard (eq (ident "x") (ident "i"))
                  (print (ident "i")))) (send (ident "R") (ident "x"))))))))))
