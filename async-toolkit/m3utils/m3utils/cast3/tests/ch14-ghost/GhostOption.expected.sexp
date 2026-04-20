(cast3-file
  (interface "GhostOption"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "last_val" (option-type (nat-sugar-type (int-lit 8)))))
  (module "GhostOption" (exports "GhostOption")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (ghost-assign (ident "last_val") (none)) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "last_val") (call "some" (ident "x"))) (send (ident "R") (ident "x"))))))))))))
