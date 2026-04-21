(cast3-file
  (interface "LoopNondetGuard"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "LoopNondetGuard" (exports "LoopNondetGuard")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (loop
          (det-sel
                (guard (ne (ident "a") (ident "b"))
                  (det-sel
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "a") (sub (ident "a") (ident "b"))))
                (guard (gt (ident "b") (ident "a"))
                  (assign (ident "b") (sub (ident "b") (ident "a")))))))) (send (ident "R") (ident "a"))))))))))
