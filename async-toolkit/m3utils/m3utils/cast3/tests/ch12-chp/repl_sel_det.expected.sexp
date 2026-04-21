(cast3-file
  (interface "ReplSelDet"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReplSelDet" (exports "ReplSelDet")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "result" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "result") (int-lit 0)) (repl-nondet-sel "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1)))
                (guard (eq (ident "x") (ident "i"))
                  (assign (ident "result") (mul (ident "i") (int-lit 10))))) (send (ident "R") (ident "result"))))))))))
