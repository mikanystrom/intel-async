(cast3-file
  (interface "Max"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Max" (exports "Max")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (det-sel
                (guard (ge (ident "a") (ident "b"))
                  (send (ident "R") (ident "a")))
                (else-guard
                  (send (ident "R") (ident "b")))))))))))
