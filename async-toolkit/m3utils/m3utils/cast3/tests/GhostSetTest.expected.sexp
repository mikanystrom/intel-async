(cast3-file
  (interface "GhostSetTest"
    (type-opaque "T" (process-type
        (port "L" - (nat-type (int-lit 0) (int-lit 31)))
        (port "R" + (nat-type (int-lit 0) (int-lit 31)))))
    (ghost-var "pending" (set-type (nat-type (int-lit 0) (int-lit 31)))))
  (module "GhostSetTest" (exports "GhostSetTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 31))) (seq (ghost-var-decl "p" (set-type (nat-type (int-lit 0) (int-lit 31)))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "p") (call "set_insert" (ident "p") (ident "x"))) (send (ident "R") (ident "x")) (ghost-assign (ident "p") (call "set_remove" (ident "p") (ident "x"))))))))))))))
