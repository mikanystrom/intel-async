(cast3-file
  (interface "AssignIntToString"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "AssignIntToString" (exports "AssignIntToString")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "s" (string-type)) (seq (recv (ident "L") (ident "x")) (assign (ident "s") (ident "x")) (print (ident "s"))))))))))
