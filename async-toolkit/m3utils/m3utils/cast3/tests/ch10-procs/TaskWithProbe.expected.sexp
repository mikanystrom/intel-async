(cast3-file
  (interface "TaskWithProbe"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskWithProbe" (exports "TaskWithProbe")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (sel
                (guard (probe (ident "L"))
                  (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))))
