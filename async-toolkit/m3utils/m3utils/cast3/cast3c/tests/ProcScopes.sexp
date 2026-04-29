(cast3-file
  (interface "ProcScopes"
    (const-def "BIAS" (int-lit 42))
    (func-forward "adjust"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcScopes" (exports "ProcScopes")
    (const-def "BIAS" (int-lit 42))
    (func-def "adjust"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (seq (var-decl "local" (nat-sugar-type (int-lit 8))) (seq (assign (ident "local") (add (ident "x") (ident "BIAS"))) (det-sel
                (guard (gt (ident "local") (int-lit 200))
                  (assign (ident "adjust") (int-lit 200)))
                (else-guard
                  (assign (ident "adjust") (ident "local")))))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "adjust" (ident "v"))))))))))))
