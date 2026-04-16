(cast3-file
  (interface "F12NestedSel"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F12NestedSel" (exports "F12NestedSel")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "r" (bits-type (int-lit 8))) (assign (ident "a") (int-lit 2)) (assign (ident "b") (int-lit 5)) (sel
                (guard (lt (ident "a") (ident "b"))
                  (sel
                (guard (gt (add (ident "a") (ident "b")) (int-lit 6))
                  (assign (ident "r") (int-lit 17)))
                (else-guard
                  (assign (ident "r") (int-lit 16)))))
                (else-guard
                  (assign (ident "r") (int-lit 34)))) (send (ident "R") (ident "r"))))))))
