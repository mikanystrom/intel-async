(cast3-file
  (interface "TaskTest"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskTest" (exports "TaskTest")
    (reveal (ident "T") (process
      (chp
        (seq (chp-task-def "forward_doubled" (formals ) (void-type) (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "y") (mul (ident "x") (int-lit 2))) (assert (eq (ident "y") (mul (ident "x") (int-lit 2))) (string-lit "double correct")) (send (ident "R") (ident "y")))))) (chp-block (loop
          (call "forward_doubled")))))))))
