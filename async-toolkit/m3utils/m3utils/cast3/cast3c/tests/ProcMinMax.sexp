(cast3-file
  (interface "ProcMinMax"
    (func-forward "min"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (func-forward "max"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcMinMax" (exports "ProcMinMax")
    (func-def "min"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (seq (var-decl "r" (nat-sugar-type (int-lit 8))) (seq (det-sel
                (guard (le (ident "a") (ident "b"))
                  (assign (ident "r") (ident "a")))
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "r") (ident "b")))) (assign (ident "min") (ident "r")))))
    (func-def "max"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (seq (var-decl "r" (nat-sugar-type (int-lit 8))) (seq (det-sel
                (guard (le (ident "a") (ident "b"))
                  (assign (ident "r") (ident "b")))
                (guard (gt (ident "a") (ident "b"))
                  (assign (ident "r") (ident "a")))) (assign (ident "max") (ident "r")))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (recv (ident "L") (ident "y")) (send (ident "R") (call "min" (ident "x") (ident "y"))) (send (ident "R") (call "max" (ident "x") (ident "y"))))))))))))
