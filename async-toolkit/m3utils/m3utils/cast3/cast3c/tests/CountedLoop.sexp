(cast3-file
  (interface "CountedLoop"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "CountedLoop" (exports "CountedLoop")
    (reveal "T" (process
      (chp
        (seq (var-decl "sum" (nat-sugar-type (int-lit 32))) (assign (ident "sum") (int-lit 0)) (elab-loop "i" (range (int-lit 0) (sub (int-lit 10) (int-lit 1))) (assign (ident "sum") (add (ident "sum") (ident "i")))) (send (ident "R") (ident "sum")) (elab-par-loop "j" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (print (ident "j")))))))))
