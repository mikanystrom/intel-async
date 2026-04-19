(cast3-file
  (interface "GhostSet"
    (type-opaque "T" (process-type
        (port "L" - (nat-type (int-lit 0) (int-lit 31)))
        (port "R" + (nat-type (int-lit 0) (int-lit 31)))))
    (ghost-var "seen" (set-type (nat-type (int-lit 0) (int-lit 31)))))
  (module "GhostSet" (exports "GhostSet")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 31))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "seen") (call (ident "set_insert") (ident "seen") (ident "x"))) (send (ident "R") (ident "x")))))))))))
