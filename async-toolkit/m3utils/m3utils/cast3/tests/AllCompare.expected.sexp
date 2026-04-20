(cast3-file
  (interface "AllCompare"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bool-type)))))
  (module "AllCompare" (exports "AllCompare")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "r" (bool-type)) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (assign (ident "r") (eq (ident "a") (ident "b"))) (assign (ident "r") (ne (ident "a") (ident "b"))) (assign (ident "r") (lt (ident "a") (ident "b"))) (assign (ident "r") (gt (ident "a") (ident "b"))) (assign (ident "r") (le (ident "a") (ident "b"))) (assign (ident "r") (ge (ident "a") (ident "b"))) (send (ident "R") (ident "r")))))))))))
