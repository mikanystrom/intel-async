(cast3-file
  (interface "ClosureRead"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ClosureRead" (exports "ClosureRead")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (seq (chp-proc-def "add_bias" (formals (formal "x" - (nat-unbounded)) (formal "b" - (nat-unbounded))) (nat-unbounded) (assign (ident "add_bias") (add (ident "x") (ident "b")))) (chp-block (seq (var-decl "bias" (nat-sugar-type (int-lit 8))) (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (assign (ident "bias") (int-lit 10)) (loop
          (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "add_bias" (ident "v") (ident "bias"))))))))))))))
