(cast3-file
  (interface "E2eSelect"
    (type-opaque "T" (process-type
        (port "Sel" - (bits-type (int-lit 1)))
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "E2eSelect" (exports "E2eSelect")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (bits-type (int-lit 1))) (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (chp-block (loop
          (seq (par (recv (ident "Sel") (ident "s")) (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (det-sel
                (guard (eq (ident "s") (int-lit 0))
                  (send (ident "R") (ident "a")))
                (guard (eq (ident "s") (int-lit 1))
                  (send (ident "R") (ident "b")))))))))))))
