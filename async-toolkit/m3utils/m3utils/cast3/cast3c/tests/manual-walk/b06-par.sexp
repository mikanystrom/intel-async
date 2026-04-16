(cast3-file
  (interface "B06Par"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B06Par" (exports "B06Par")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "R") (add (ident "a") (ident "b")))))))))
