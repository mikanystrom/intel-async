(cast3-file
  (interface "ProcAbort"
    (func-forward "check_positive"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcAbort" (exports "ProcAbort")
    (func-def "check_positive"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (det-sel
                (guard (gt (ident "x") (int-lit 0))
                  (assign (ident "check_positive") (ident "x")))
                (guard (eq (ident "x") (int-lit 0))
                  (abort))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "check_positive" (ident "v"))))))))))))
