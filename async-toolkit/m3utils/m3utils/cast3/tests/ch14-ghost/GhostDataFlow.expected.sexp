(cast3-file
  (interface "GhostDataFlow"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "shadow" (nat-unbounded)))
  (module "GhostDataFlow" (exports "GhostDataFlow")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "shadow") (ident "x")) (send (ident "R") (ident "x")))))))))))
