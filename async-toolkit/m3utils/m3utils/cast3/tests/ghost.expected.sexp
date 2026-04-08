(cast3-file
  (interface "Accumulator"
    (type-opaque "T"
      (process-type
        (port "L" - (nat-sugar-type (int-lit 16)))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "Accumulator" (exports "Accumulator")
    (reveal "T" (process
      (chp
        (seq
          (var-decl-init "sum" (nat-sugar-type (int-lit 32)) (int-lit 0))
          (ghost-var-decl-init "total" (nat-unbounded) (int-lit 0))
          (loop
            (seq
              (var-decl "x" (nat-sugar-type (int-lit 16)))
              (recv (ident "L") (ident "x"))
              (ghost-assign (ident "total") (add (ident "total") (ident "x")))
              (assign (ident "sum") (add (ident "sum") (ident "x")))
              (assert (eq (ident "sum") (ident "total")))
              (send (ident "R") (ident "sum"))))))))))
