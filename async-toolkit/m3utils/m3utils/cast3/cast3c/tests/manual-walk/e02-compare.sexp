(cast3-file
  (interface "E02Compare"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "E02Compare" (exports "E02Compare")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (assign (ident "a") (int-lit 1)) (assign (ident "b") (int-lit 2)) (send (ident "R") (eq (ident "a") (ident "b"))) (send (ident "R") (ne (ident "a") (ident "b"))) (send (ident "R") (lt (ident "a") (ident "b"))) (send (ident "R") (gt (ident "a") (ident "b"))) (send (ident "R") (le (ident "a") (ident "b"))) (send (ident "R") (ge (ident "a") (ident "b")))))))))
