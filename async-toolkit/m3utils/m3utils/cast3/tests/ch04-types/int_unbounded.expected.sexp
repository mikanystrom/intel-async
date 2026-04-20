(cast3-file
  (interface "IntUnbounded"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "IntUnbounded" (exports "IntUnbounded")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (int-unbounded)) (seq (assign (ident "x") (neg (int-lit 999999))) (send (ident "R") (add (ident "x") (int-lit 1000000)))))))))))
