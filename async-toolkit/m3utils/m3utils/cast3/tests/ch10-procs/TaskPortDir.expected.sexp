(cast3-file
  (interface "TaskPortDir"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskPortDir" (exports "TaskPortDir")
    (reveal "T" (process
      (chp
        (seq (chp-task-def "do_work" (formals (formal "In" - (port-type (nat-sugar-type (int-lit 8)))) (formal "Out" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (recv (ident "In") (ident "x")) (send (ident "Out") (add (ident "x") (int-lit 1))))))) (chp-block (loop
          (call (ident "do_work") (ident "L") (ident "R"))))))))))
