(cast3-file
  (interface "MutualRecursion"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "MutualRecursion" (exports "MutualRecursion")
    (func-def "is_even"
      (formals (formal "n" - (nat-unbounded)))
      (bool-type)
      (assign (ident "is_even") (cond-expr (eq (ident "n") (int-lit 0)) (bool-lit #t) (call (ident "is_odd") (sub (ident "n") (int-lit 1))))))
    (func-def "is_odd"
      (formals (formal "n" - (nat-unbounded)))
      (bool-type)
      (assign (ident "is_odd") (cond-expr (eq (ident "n") (int-lit 0)) (bool-lit #f) (call (ident "is_even") (sub (ident "n") (int-lit 1))))))
    (reveal "T" (process
      (chp
        (send (ident "R") (call (ident "b2i") (call (ident "is_even") (int-lit 6)))))))))
