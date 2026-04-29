(cast3-file
  (interface "ProcWideInt"
    (func-forward "add128"
      (formals (formal "a" - (nat-sugar-type (int-lit 128))) (formal "b" - (nat-sugar-type (int-lit 128))))
      (nat-sugar-type (int-lit 128)))
    (func-forward "mul128"
      (formals (formal "a" - (nat-sugar-type (int-lit 128))) (formal "b" - (nat-sugar-type (int-lit 128))))
      (nat-sugar-type (int-lit 128)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 128)))
        (port "R" + (nat-sugar-type (int-lit 128))))))
  (module "ProcWideInt" (exports "ProcWideInt")
    (func-def "add128"
      (formals (formal "a" - (nat-sugar-type (int-lit 128))) (formal "b" - (nat-sugar-type (int-lit 128))))
      (nat-sugar-type (int-lit 128))
      (assign (ident "add128") (add (ident "a") (ident "b"))))
    (func-def "mul128"
      (formals (formal "a" - (nat-sugar-type (int-lit 128))) (formal "b" - (nat-sugar-type (int-lit 128))))
      (nat-sugar-type (int-lit 128))
      (assign (ident "mul128") (mul (ident "a") (ident "b"))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 128))) (var-decl "y" (nat-sugar-type (int-lit 128))) (seq (recv (ident "L") (ident "x")) (recv (ident "L") (ident "y")) (send (ident "R") (call "add128" (ident "x") (ident "y"))) (send (ident "R") (call "mul128" (ident "x") (ident "y"))))))))))))
