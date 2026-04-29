(cast3-file
  (interface "ProcSum"
    (func-forward "sum"
      (formals (formal "n" - (nat-sugar-type (int-lit 16))))
      (nat-sugar-type (int-lit 16)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 16)))
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "ProcSum" (exports "ProcSum")
    (func-def "sum"
      (formals (formal "n" - (nat-sugar-type (int-lit 16))))
      (nat-sugar-type (int-lit 16))
      (seq (var-decl "i" (nat-sugar-type (int-lit 16))) (var-decl "acc" (nat-sugar-type (int-lit 16))) (seq (assign (ident "acc") (int-lit 0)) (assign (ident "i") (int-lit 0)) (loop
          (det-sel
                (guard (lt (ident "i") (ident "n"))
                  (seq (assign (ident "acc") (add (ident "acc") (ident "i"))) (assign (ident "i") (add (ident "i") (int-lit 1))))))) (assign (ident "sum") (ident "acc")))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "sum" (ident "x"))))))))))))
