(cast3-file
  (interface "ProcShadow"
    (const-def "SCALE" (int-lit 10))
    (func-forward "f"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcShadow" (exports "ProcShadow")
    (const-def "SCALE" (int-lit 10))
    (func-def "f"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (assign (ident "x") (ident "SCALE")) (assign (ident "f") (ident "x")))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "f" (ident "x"))))))))))))
