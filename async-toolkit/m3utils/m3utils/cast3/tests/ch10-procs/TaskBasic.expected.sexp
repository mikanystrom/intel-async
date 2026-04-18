(cast3-file
  (interface "TaskBasic"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskBasic" (exports "TaskBasic")
    (reveal "T" (process
      (chp
        (seq (chp-task-def "do_copy" (formals (formal "A" - (port-type (nat-sugar-type (int-lit 8)))) (formal "B" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (recv (ident "A") (ident "x")) (send (ident "B") (ident "x")))))) (chp-block (loop
          (call (ident "do_copy") (ident "L") (ident "R"))))))))))
