(cast3-file
  (interface "ProcMutual"
    (func-forward "is_even"
      (formals (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 1)))
    (func-forward "is_odd"
      (formals (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 1)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 1))))))
  (module "ProcMutual" (exports "ProcMutual")
    (func-def "is_even"
      (formals (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 1))
      (det-sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "is_even") (int-lit 1)))
                (guard (gt (ident "n") (int-lit 0))
                  (assign (ident "is_even") (call "is_odd" (sub (ident "n") (int-lit 1)))))))
    (func-def "is_odd"
      (formals (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 1))
      (det-sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "is_odd") (int-lit 0)))
                (guard (gt (ident "n") (int-lit 0))
                  (assign (ident "is_odd") (call "is_even" (sub (ident "n") (int-lit 1)))))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "is_even" (ident "x"))))))))))))
