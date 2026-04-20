(cast3-file
  (interface "ProcReturnVal"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcReturnVal" (exports "ProcReturnVal")
    (func-def "clamp"
      (formals (formal "x" - (nat-unbounded)) (formal "lo" - (nat-unbounded)) (formal "hi" - (nat-unbounded)))
      (nat-unbounded)
      (seq (var-decl "r" (nat-unbounded)) (seq (det-sel
                (guard (lt (ident "x") (ident "lo"))
                  (assign (ident "r") (ident "lo")))
                (guard (gt (ident "x") (ident "hi"))
                  (assign (ident "r") (ident "hi")))
                (else-guard
                  (assign (ident "r") (ident "x")))) (assign (ident "clamp") (ident "r")))))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (call "clamp" (int-lit 200) (int-lit 10) (int-lit 100))))))))
