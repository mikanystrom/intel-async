(cast3-file
  (interface "TaskNoRecurse"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskNoRecurse" (exports "TaskNoRecurse")
    (reveal "T" (process
      (chp
        (seq (chp-task-def "add_one" (formals (formal "A" - (port-type (nat-sugar-type (int-lit 8)))) (formal "B" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (recv (ident "A") (ident "x")) (send (ident "B") (add (ident "x") (int-lit 1))))))) (chp-task-def "mul_two" (formals (formal "A" - (port-type (nat-sugar-type (int-lit 8)))) (formal "B" + (port-type (nat-sugar-type (int-lit 8))))) (void-type) (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (recv (ident "A") (ident "x")) (send (ident "B") (mul (ident "x") (int-lit 2))))))) (chp-block (loop
          (seq (call (ident "add_one") (ident "L") (ident "R")) (call (ident "mul_two") (ident "L") (ident "R")))))))))))
