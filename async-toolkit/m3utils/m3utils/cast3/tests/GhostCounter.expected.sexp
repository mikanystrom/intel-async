(cast3-file
  (interface "GhostCounter"
    (type-opaque "T" (process-type
        (port "Inc" - (bool-type))
        (port "Count" + (nat-sugar-type (int-lit 8))))))
  (module "GhostCounter" (exports "GhostCounter")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (seq (assign (ident "n") (int-lit 0)) (ghost-var-decl "total" (nat-unbounded)) (chp-block (seq (ghost-assign (ident "total") (int-lit 0)) (loop
          (chp-block (seq (var-decl "cmd" (bool-type)) (seq (recv (ident "Inc") (ident "cmd")) (sel
                (guard (eq (ident "cmd") (bool-lit #t))
                  (seq (ghost-assign (ident "total") (add (ident "total") (int-lit 1))) (assign (ident "n") (add (ident "n") (int-lit 1))) (assert (eq (ident "n") (ident "total")))))
                (guard (eq (ident "cmd") (bool-lit #f))
                  (skip))) (send (ident "Count") (ident "n"))))))))))))))))
