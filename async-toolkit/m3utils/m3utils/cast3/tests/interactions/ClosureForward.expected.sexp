(cast3-file
  (interface "ClosureForward"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ClosureForward" (exports "ClosureForward")
    (const-def "BIAS" (int-lit 10))
    (const-def "OFFSET" (int-lit 5))
    (func-def "get_adjust"
      (formals )
      (nat-unbounded)
      (assign (ident "get_adjust") (add (ident "BIAS") (ident "OFFSET"))))
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (call "get_adjust"))))))))))))
