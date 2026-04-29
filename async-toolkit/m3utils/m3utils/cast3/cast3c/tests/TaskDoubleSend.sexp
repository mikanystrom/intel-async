(cast3-file
  (interface "TaskDoubleSend"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskDoubleSend" (exports "TaskDoubleSend")
    (reveal (ident "T") (process
      (chp
        (seq (chp-task-def "inner" (formals (formal "In" - (port-type (nat-sugar-type (int-lit 8)))) (formal "Out" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (send (ident "Out") (add (ident "x") (int-lit 1))))))) (chp-task-def "outer" (formals (formal "In" - (port-type (nat-sugar-type (int-lit 8)))) (formal "Out" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (seq (call "inner" (ident "In") (ident "Out")) (call "inner" (ident "In") (ident "Out")))) (chp-block (loop
          (call "outer" (ident "L") (ident "R"))))))))))
