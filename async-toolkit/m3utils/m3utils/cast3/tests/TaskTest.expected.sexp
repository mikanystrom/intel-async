(cast3-file
  (interface "TaskTest"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskTest" (exports "TaskTest")
    (func-def "double"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "double") (mul (ident "x") (int-lit 2))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "double" (ident "x"))))))))))))
