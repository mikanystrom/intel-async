(cast3-file
  (interface "InferFromFunc"
    (func-forward "is_positive"
      (formals (formal "x" - (nat-unbounded)))
      (bool-type))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferFromFunc" (exports "InferFromFunc")
    (func-def "is_positive"
      (formals (formal "x" - (nat-unbounded)))
      (bool-type)
      (det-sel
                (guard (gt (ident "x") (int-lit 0))
                  (assign (ident "is_positive") (bool-lit #t)))
                (else-guard
                  (assign (ident "is_positive") (bool-lit #f)))))
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "result" (bool-type)) (seq (assign (ident "result") (call "is_positive" (int-lit 42))) (det-sel
                (guard (eq (ident "result") (bool-lit #t))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))))
