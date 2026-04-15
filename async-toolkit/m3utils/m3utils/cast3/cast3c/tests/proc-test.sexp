(cast3-file
  (interface "ProcTest"
    (func-def "dbl"
      (formals (formal "x"  (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (assign (ident "dbl") (add (ident "x") (ident "x"))))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcTest" (exports "ProcTest")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "v")) (send (ident "R") (call "dbl" (ident "v"))))))))))
