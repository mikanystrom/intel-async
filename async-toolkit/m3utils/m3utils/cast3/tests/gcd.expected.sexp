(cast3-file
  (interface "GCD"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 32)))
        (port "B" - (nat-sugar-type (int-lit 32)))
        (port "Result" + (nat-sugar-type (int-lit 32))))))
  (module "GCD" (exports "GCD")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 32))) (var-decl "b" (nat-sugar-type (int-lit 32))) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (ghost-var-decl "iters" (nat-unbounded)) (chp-block (seq (ghost-assign (ident "iters") (int-lit 0)) (loop
          (sel
                (guard (ne (ident "a") (ident "b"))
                  (seq (sel
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "a") (sub (ident "a") (ident "b"))))
                (guard (gt (ident "b") (ident "a"))
                  (assign (ident "b") (sub (ident "b") (ident "a"))))) (ghost-assign (ident "iters") (add (ident "iters") (int-lit 1))))))) (assert (eq (ident "a") (ident "b"))) (send (ident "Result") (ident "a")))))))))))))
