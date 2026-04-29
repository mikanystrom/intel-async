(cast3-file
  (interface "ProcFact"
    (func-forward "fact"
      (formals (formal "n" - (nat-sugar-type (int-lit 32))))
      (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 32)))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "ProcFact" (exports "ProcFact")
    (func-def "fact"
      (formals (formal "n" - (nat-sugar-type (int-lit 32))))
      (nat-sugar-type (int-lit 32))
      (det-sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "fact") (int-lit 1)))
                (guard (gt (ident "n") (int-lit 0))
                  (assign (ident "fact") (mul (ident "n") (call "fact" (sub (ident "n") (int-lit 1))))))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "fact" (ident "x"))))))))))))
