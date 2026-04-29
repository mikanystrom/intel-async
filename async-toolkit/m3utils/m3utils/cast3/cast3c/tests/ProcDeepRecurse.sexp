(cast3-file
  (interface "ProcDeepRecurse"
    (func-forward "countdown"
      (formals (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcDeepRecurse" (exports "ProcDeepRecurse")
    (func-def "countdown"
      (formals (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (det-sel
                (guard (eq (ident "n") (int-lit 0))
                  (assign (ident "countdown") (int-lit 0)))
                (guard (gt (ident "n") (int-lit 0))
                  (assign (ident "countdown") (add (int-lit 1) (call "countdown" (sub (ident "n") (int-lit 1))))))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "countdown" (ident "v"))))))))))))
