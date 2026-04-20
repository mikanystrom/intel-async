(cast3-file
  (interface "CondNested"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "CondNested" (exports "CondNested")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (cond-expr (gt (ident "x") (int-lit 10)) (cond-expr (gt (ident "x") (int-lit 20)) (int-lit 2) (int-lit 1)) (int-lit 0)))))))))))
