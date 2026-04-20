(cast3-file
  (interface "AllCHPOps"
    (type-opaque "T" (process-type
        (port "In1" - (nat-sugar-type (int-lit 16)))
        (port "In2" - (nat-sugar-type (int-lit 16)))
        (port "Out1" + (nat-sugar-type (int-lit 16)))
        (port "Out2" + (nat-sugar-type (int-lit 16)))
        (port "Flag" + (bool-type)))))
  (module "AllCHPOps" (exports "AllCHPOps")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 16))) (var-decl "b" (nat-sugar-type (int-lit 16))) (var-decl "c" (nat-sugar-type (int-lit 16))) (var-decl "flag" (bool-type)) (seq (recv (ident "In1") (ident "a")) (recv (ident "In2") (ident "b")) (assign (ident "c") (add (ident "a") (ident "b"))) (assign (ident "c") (sub (ident "c") (int-lit 1))) (assign (ident "c") (mul (ident "a") (ident "b"))) (assign (ident "c") (div (ident "c") (int-lit 2))) (assign (ident "c") (mod (ident "c") (int-lit 100))) (assign (ident "flag") (lt (ident "a") (ident "b"))) (assign (ident "flag") (eq (ident "a") (ident "b"))) (assign (ident "c") (bit-and (ident "a") (ident "b"))) (assign (ident "c") (bit-or (ident "a") (ident "b"))) (assign (ident "c") (bit-xor (ident "a") (ident "b"))) (assign (ident "c") (bit-not (ident "a"))) (sel
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "c") (ident "a")))
                (guard (le (ident "a") (ident "b"))
                  (assign (ident "c") (ident "b")))) (send (ident "Out1") (ident "c")) (send (ident "Out2") (ident "a")) (send (ident "Flag") (ident "flag")) (skip) (print (string-lit "done"))))))))))
