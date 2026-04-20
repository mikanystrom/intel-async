(cast3-file
  (interface "MutualRecur"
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
    (const-def "FOUR_EVEN" (call "is_even" (int-lit 4)))
    (const-def "THREE_ODD" (call "is_odd" (int-lit 3)))
    (type-opaque "T" (process-type
        (port "N" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bool-type)))))
  (module "MutualRecur" (exports "MutualRecur")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "N") (ident "n")) (send (ident "R") (call "is_even" (ident "n"))))))))))))
