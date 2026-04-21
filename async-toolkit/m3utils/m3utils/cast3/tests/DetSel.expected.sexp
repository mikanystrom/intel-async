(cast3-file
  (interface "DetSel"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DetSel" (exports "DetSel")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (det-sel
                (guard (gt (ident "a") (ident "b"))
                  (send (ident "R") (ident "a")))
                (guard (gt (ident "b") (ident "a"))
                  (send (ident "R") (ident "b")))
                (guard (eq (ident "a") (ident "b"))
                  (send (ident "R") (ident "a")))))))))))))
