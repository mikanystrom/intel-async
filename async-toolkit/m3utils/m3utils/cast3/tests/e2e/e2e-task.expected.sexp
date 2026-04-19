(cast3-file
  (interface "TaskTest"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskTest" (exports "TaskTest")
    (reveal "T" (process
      (chp
        (seq (chp-task-def "forward_doubled" (formals ) (void-type) (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (var-decl "y" (nat-sugar-type (int-lit 8))) (assign (ident "y") (mul (ident "x") (int-lit 2))) (assert (eq (ident "y") (mul (ident "x") (int-lit 2))) (string-lit "double correct")) (send (ident "R") (ident "y")))) (chp-block (loop
          (call (ident "forward_doubled"))))))))))
