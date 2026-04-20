(cast3-file
  (interface "LoopGuarded"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "LoopGuarded" (exports "LoopGuarded")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "a")) (recv (ident "L") (ident "b")) (loop
          (sel
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "a") (sub (ident "a") (ident "b"))))
                (guard (gt (ident "b") (ident "a"))
                  (assign (ident "b") (sub (ident "b") (ident "a")))))) (send (ident "R") (ident "a"))))))))))
