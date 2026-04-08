(cast3-file
  (interface "GhostCounter"
    (type-opaque "T"
      (process-type
        (port "Inc" - (bool-type))
        (port "Count" + (nat-sugar-type (int-lit 8))))))
  (module "GhostCounter" (exports "GhostCounter")
    (reveal "T" (process
      (chp
        (seq
          (var-decl-init "n" (nat-sugar-type (int-lit 8)) (int-lit 0))
          (ghost-var-decl-init "total" (nat-unbounded) (int-lit 0))
          (loop
            (seq
              (var-decl "cmd" (bool-type))
              (recv (ident "Inc") (ident "cmd"))
              (sel
                (guard (eq (ident "cmd") (bool-lit true))
                  (seq
                    (ghost-assign (ident "total") (add (ident "total") (int-lit 1)))
                    (assign (ident "n") (add (ident "n") (int-lit 1)))
                    (assert (eq (ident "n") (ident "total")))))
                (guard (eq (ident "cmd") (bool-lit false))
                  (skip)))
              (send (ident "Count") (ident "n"))))))))))
