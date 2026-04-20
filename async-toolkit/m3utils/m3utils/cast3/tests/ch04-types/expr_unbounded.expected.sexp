(cast3-file
  (interface "ExprUnbounded"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "ExprUnbounded" (exports "ExprUnbounded")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "b" (bits-type (int-lit 8))) (seq (assign (ident "b") (add (int-lit 200) (int-lit 100))) (send (ident "R") (ident "b"))))))))))
