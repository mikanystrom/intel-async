(cast3-file
  (interface "GhostSetNat"
    (type-opaque "T" (process-type
        (port "L" - (nat-type (int-lit 0) (int-lit 31)))
        (port "R" + (nat-type (int-lit 0) (int-lit 31)))))
    (ghost-var "seen" (set-type (nat-type (int-lit 0) (int-lit 31)))))
  (module "GhostSetNat" (exports "GhostSetNat")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 31))) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "seen") (call "set_insert" (ident "seen") (ident "x"))) (send (ident "R") (ident "x")))))))))))
