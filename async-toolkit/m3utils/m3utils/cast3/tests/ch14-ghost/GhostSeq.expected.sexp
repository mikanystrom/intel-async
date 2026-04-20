(cast3-file
  (interface "GhostSeq"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "trace" (seq-type (nat-unbounded))))
  (module "GhostSeq" (exports "GhostSeq")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "trace") (call "append" (ident "trace") (ident "x"))) (send (ident "R") (ident "x")))))))))))
