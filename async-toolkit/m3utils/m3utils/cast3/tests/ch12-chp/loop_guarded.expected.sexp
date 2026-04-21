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
                (guard (bool-lit #t)
                  (post-dec (ident "a")))
                (guard (bool-lit #t)
                  (post-dec (ident "b"))))) (send (ident "R") (ident "a"))))))))))
