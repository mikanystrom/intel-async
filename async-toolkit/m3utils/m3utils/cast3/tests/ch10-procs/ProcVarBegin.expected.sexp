(cast3-file
  (interface "ProcVarBegin"
    (func-forward "median"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)) (formal "c" - (nat-unbounded)))
      (nat-unbounded)))
  (module "ProcVarBegin" (exports "ProcVarBegin")
    (func-def "median"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)) (formal "c" - (nat-unbounded)))
      (nat-unbounded)
      (seq (var-decl "lo" (nat-unbounded)) (var-decl "hi" (nat-unbounded)) (var-decl "mid" (nat-unbounded)) (seq (det-sel
                (guard (le (ident "a") (ident "b"))
                  (seq (assign (ident "lo") (ident "a")) (assign (ident "hi") (ident "b"))))
                (else-guard
                  (seq (assign (ident "lo") (ident "b")) (assign (ident "hi") (ident "a"))))) (det-sel
                (guard (le (ident "c") (ident "lo"))
                  (assign (ident "mid") (ident "lo")))
                (guard (ge (ident "c") (ident "hi"))
                  (assign (ident "mid") (ident "hi")))
                (else-guard
                  (assign (ident "mid") (ident "c")))) (assign (ident "median") (ident "mid")))))))
