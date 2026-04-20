(cast3-file
  (interface "AbortTest"
    (type-opaque "T" (process-type
        (port "Cmd" - (nat-sugar-type (int-lit 2)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AbortTest" (exports "AbortTest")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "cmd" (nat-sugar-type (int-lit 2))) (loop
          (seq (recv (ident "Cmd") (ident "cmd")) (sel
                (guard (eq (ident "cmd") (int-lit 0))
                  (send (ident "R") (int-lit 0)))
                (guard (eq (ident "cmd") (int-lit 1))
                  (send (ident "R") (int-lit 1)))
                (guard (eq (ident "cmd") (int-lit 2))
                  (send (ident "R") (int-lit 2)))
                (guard (eq (ident "cmd") (int-lit 3))
                  (abort))))))))))))
