(cast3-file
  (interface "MutRecTest"
    (func-forward "is_even"
      (formals (formal "n" - (nat-unbounded)))
      (bool-type))
    (func-forward "is_odd"
      (formals (formal "n" - (nat-unbounded)))
      (bool-type))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "MutRecTest" (exports "MutRecTest")
    (func-def "is_even"
      (formals (formal "n" - (nat-unbounded)))
      (bool-type)
      (sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "is_even") (bool-lit #t)))
                (guard (gt (ident "n") (int-lit 0))
                  (assign (ident "is_even") (call "is_odd" (sub (ident "n") (int-lit 1)))))))
    (func-def "is_odd"
      (formals (formal "n" - (nat-unbounded)))
      (bool-type)
      (sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "is_odd") (bool-lit #f)))
                (guard (gt (ident "n") (int-lit 0))
                  (assign (ident "is_odd") (call "is_even" (sub (ident "n") (int-lit 1)))))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "result" (nat-sugar-type (int-lit 8))) (seq (assert (call "is_even" (int-lit 0)) (string-lit "0 is even")) (assert (call "is_odd" (int-lit 1)) (string-lit "1 is odd")) (assert (call "is_even" (int-lit 4)) (string-lit "4 is even")) (assert (call "is_odd" (int-lit 7)) (string-lit "7 is odd")) (assert (bit-not (call "is_even" (int-lit 3))) (string-lit "3 is not even")) (assert (bit-not (call "is_odd" (int-lit 6))) (string-lit "6 is not odd")) (assign (ident "result") (int-lit 1)) (print (ident "result")) (send (ident "R") (ident "result"))))))))))
