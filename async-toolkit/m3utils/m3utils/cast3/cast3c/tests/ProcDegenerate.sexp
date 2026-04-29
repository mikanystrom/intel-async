(cast3-file
  (interface "ProcDegenerate"
    (func-forward "noop"
      (formals )
      (void-type))
    (func-forward "always_zero"
      (formals )
      (nat-sugar-type (int-lit 8)))
    (func-forward "identity"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcDegenerate" (exports "ProcDegenerate")
    (func-def "noop"
      (formals )
      (void-type)
      (skip))
    (func-def "always_zero"
      (formals )
      (nat-sugar-type (int-lit 8))
      (assign (ident "always_zero") (int-lit 0)))
    (func-def "identity"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (assign (ident "identity") (ident "x")))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (call "noop") (recv (ident "L") (ident "v")) (send (ident "R") (call "identity" (ident "v"))) (send (ident "R") (call "always_zero")))))))))))
