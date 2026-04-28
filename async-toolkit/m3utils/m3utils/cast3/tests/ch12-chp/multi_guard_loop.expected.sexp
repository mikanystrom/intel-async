(cast3-file
  (interface "MultiGuardLoop"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "MultiGuardLoop" (exports "MultiGuardLoop")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "a")) (recv (ident "L") (ident "b")) (loop
          (det-sel
                (guard (gt (ident "a") (int-lit 0))
                  (post-dec (ident "a")))
                (guard (gt (ident "b") (int-lit 0))
                  (post-dec (ident "b"))))) (send (ident "R") (ident "a")) (send (ident "R") (ident "b"))))))))))
