(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Inc" - (bool-type))
        (port "Val" + (nat-sugar-type (int-lit 16))))))
  (module "Counter" (exports "Counter")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "n" (nat-sugar-type (int-lit 16)) (int-lit 0)) (loop
          (seq (recv (ident "Inc") (ident "n")) (assign (ident "n") (add (ident "n") (int-lit 1))) (send (ident "Val") (ident "n")))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-sugar-type (int-lit 16))) (seq (assign (ident "n") (int-lit 0)) (loop
          (seq (recv (ident "Inc") (ident "n")) (assign (ident "n") (add (ident "n") (int-lit 1))) (send (ident "Val") (ident "n"))))))))))))
>>>>>>> origin/csp-decomposition
