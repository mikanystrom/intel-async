(cast3-file
  (interface "ProcInTask"
    (func-forward "transform"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcInTask" (exports "ProcInTask")
    (func-def "transform"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (det-sel
                (guard (gt (ident "x") (int-lit 100))
                  (assign (ident "transform") (int-lit 100)))
                (else-guard
                  (assign (ident "transform") (mul (ident "x") (int-lit 2))))))
    (reveal (ident "T") (process
      (chp
        (seq (chp-task-def "process_and_send" (formals (formal "In" - (port-type (nat-sugar-type (int-lit 8)))) (formal "Out" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (assign (ident "y") (call "transform" (ident "x"))) (send (ident "Out") (ident "y")) (recv (ident "In") (ident "x")) (assign (ident "y") (call "transform" (ident "x"))) (send (ident "Out") (ident "y")))))) (chp-block (loop
          (call "process_and_send" (ident "L") (ident "R"))))))))))
