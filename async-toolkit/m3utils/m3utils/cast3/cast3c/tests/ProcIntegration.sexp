(cast3-file
  (interface "ProcIntegration"
    (func-forward "clamp"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))) (formal "lo" - (nat-sugar-type (int-lit 8))) (formal "hi" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (func-forward "abs_diff"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcIntegration" (exports "ProcIntegration")
    (func-def "clamp"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))) (formal "lo" - (nat-sugar-type (int-lit 8))) (formal "hi" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (det-sel
                (guard (lt (ident "x") (ident "lo"))
                  (assign (ident "clamp") (ident "lo")))
                (guard (gt (ident "x") (ident "hi"))
                  (assign (ident "clamp") (ident "hi")))
                (else-guard
                  (assign (ident "clamp") (ident "x")))))
    (func-def "abs_diff"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (det-sel
                (guard (ge (ident "a") (ident "b"))
                  (assign (ident "abs_diff") (sub (ident "a") (ident "b"))))
                (guard (lt (ident "a") (ident "b"))
                  (assign (ident "abs_diff") (sub (ident "b") (ident "a"))))))
    (reveal (ident "T") (process
      (chp
        (seq (chp-task-def "process_pair" (formals (formal "In" - (port-type (nat-sugar-type (int-lit 8)))) (formal "Out" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (recv (ident "In") (ident "y")) (send (ident "Out") (call "clamp" (call "abs_diff" (ident "x") (ident "y")) (int-lit 0) (int-lit 100))))))) (chp-block (loop
          (call "process_pair" (ident "L") (ident "R"))))))))))
