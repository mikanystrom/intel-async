(cast3-file
  (interface "ProcOutOnly"
    (func-forward "compute"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))) (formal "sum" + (nat-sugar-type (int-lit 8))) (formal "diff" + (nat-sugar-type (int-lit 8))))
      (void-type))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcOutOnly" (exports "ProcOutOnly")
    (func-def "compute"
      (formals (formal "a" - (nat-sugar-type (int-lit 8))) (formal "b" - (nat-sugar-type (int-lit 8))) (formal "sum" + (nat-sugar-type (int-lit 8))) (formal "diff" + (nat-sugar-type (int-lit 8))))
      (void-type)
      (seq (assign (ident "sum") (add (ident "a") (ident "b"))) (assign (ident "diff") (sub (ident "a") (ident "b")))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (var-decl "s" (nat-sugar-type (int-lit 8))) (var-decl "d" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (recv (ident "L") (ident "y")) (call "compute" (ident "x") (ident "y") (ident "s") (ident "d")) (send (ident "R") (ident "s")) (send (ident "R") (ident "d")))))))))))
