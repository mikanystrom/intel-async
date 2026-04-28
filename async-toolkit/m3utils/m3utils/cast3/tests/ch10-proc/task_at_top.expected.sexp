(cast3-file
  (interface "TaskAtTop"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskAtTop" (exports "TaskAtTop")
    (reveal (ident "T") (process
      (chp
        (chp-proc-def "double" (formals (formal "x" - (nat-sugar-type (int-lit 8)))) (nat-sugar-type (int-lit 8)) (assign (ident "double") (add (ident "x") (ident "x"))))
        (chp-task-def "drain" (formals (formal "ch" - (port-type (nat-sugar-type (int-lit 8))))) (void-type) (recv (ident "ch") (ident "x")))
        (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "double" (ident "v")))))))))))
