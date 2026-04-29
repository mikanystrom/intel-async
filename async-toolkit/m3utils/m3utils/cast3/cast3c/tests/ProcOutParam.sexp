(cast3-file
  (interface "ProcOutParam"
    (func-forward "swap"
      (formals (formal "a" +- (nat-sugar-type (int-lit 8))) (formal "b" +- (nat-sugar-type (int-lit 8))))
      (void-type))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcOutParam" (exports "ProcOutParam")
    (func-def "swap"
      (formals (formal "a" +- (nat-sugar-type (int-lit 8))) (formal "b" +- (nat-sugar-type (int-lit 8))))
      (void-type)
      (seq (var-decl "t" (nat-sugar-type (int-lit 8))) (seq (assign (ident "t") (ident "a")) (assign (ident "a") (ident "b")) (assign (ident "b") (ident "t")))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (recv (ident "L") (ident "y")) (call "swap" (ident "x") (ident "y")) (send (ident "R") (ident "x")) (send (ident "R") (ident "y")))))))))))
