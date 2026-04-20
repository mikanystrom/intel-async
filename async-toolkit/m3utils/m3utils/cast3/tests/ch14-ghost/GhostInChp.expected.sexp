(cast3-file
  (interface "GhostInChp"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "GhostInChp" (exports "GhostInChp")
    (reveal "(ident "T")" (process
      (chp
        (seq (ghost-var-decl-init "local_count" (nat-unbounded) (int-lit 0)) (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "local_count") (add (ident "local_count") (int-lit 1))) (send (ident "R") (ident "x"))))))))))))
