(cast3-file
  (interface "ProcLocal"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcLocal" (exports "ProcLocal")
    (reveal "T" (process
      (chp
        (seq (chp-proc-def "inc" (formals (formal "x" - (nat-unbounded))) (nat-unbounded) (assign (ident "inc") (add (ident "x") (int-lit 1)))) (var-decl "v" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "v")) (send (ident "R") (call (ident "inc") (ident "v"))))))))))))
