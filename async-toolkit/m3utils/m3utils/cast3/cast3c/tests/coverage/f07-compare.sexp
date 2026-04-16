(cast3-file
  (interface "F07Compare"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F07Compare" (exports "F07Compare")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "r" (bits-type (int-lit 8))) (assign (ident "a") (int-lit 5)) (assign (ident "b") (int-lit 7)) (assign (ident "r") (int-lit 0)) (sel
                (guard (eq (ident "a") (ident "b"))
                  (assign (ident "r") (int-lit 1)))
                (else-guard
                  (assign (ident "r") (add (ident "r") (int-lit 1))))) (sel
                (guard (ne (ident "a") (ident "b"))
                  (assign (ident "r") (add (ident "r") (int-lit 2))))
                (else-guard
                  (skip))) (sel
                (guard (lt (ident "a") (ident "b"))
                  (assign (ident "r") (add (ident "r") (int-lit 4))))
                (else-guard
                  (skip))) (sel
                (guard (gt (ident "a") (ident "b"))
                  (skip))
                (else-guard
                  (assign (ident "r") (add (ident "r") (int-lit 8))))) (sel
                (guard (le (ident "a") (ident "b"))
                  (assign (ident "r") (add (ident "r") (int-lit 16))))
                (else-guard
                  (skip))) (sel
                (guard (ge (ident "a") (ident "b"))
                  (skip))
                (else-guard
                  (assign (ident "r") (add (ident "r") (int-lit 32))))) (send (ident "R") (ident "r"))))))))
