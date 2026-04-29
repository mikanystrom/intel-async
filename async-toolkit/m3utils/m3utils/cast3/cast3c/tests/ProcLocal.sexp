(cast3-file
  (interface "ProcLocal"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcLocal" (exports "ProcLocal")
    (reveal (ident "T") (process
      (chp
        (seq (chp-proc-def "dbl" (formals (formal "x" - (nat-sugar-type (int-lit 8)))) (nat-sugar-type (int-lit 8)) (assign (ident "dbl") (add (ident "x") (ident "x")))) (chp-block (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "dbl" (ident "v"))))))))))))))
