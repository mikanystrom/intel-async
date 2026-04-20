(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Count" + (nat-type (int-lit 0) (int-lit 99))))))
  (module "Counter" (exports "Counter")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "n" (nat-type (int-lit 0) (int-lit 99)) (int-lit 0)) (loop
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-type (int-lit 0) (int-lit 99))) (seq (assign (ident "n") (int-lit 0)) (loop
>>>>>>> origin/csp-decomposition
          (seq (send (ident "Count") (ident "n")) (sel
                (guard (lt (ident "n") (int-lit 99))
                  (assign (ident "n") (add (ident "n") (int-lit 1))))
                (guard (eq (ident "n") (int-lit 99))
<<<<<<< HEAD
                  (assign (ident "n") (int-lit 0)))))))))))))
=======
                  (assign (ident "n") (int-lit 0))))))))))))))
>>>>>>> origin/csp-decomposition
