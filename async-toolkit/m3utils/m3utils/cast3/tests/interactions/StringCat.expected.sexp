(cast3-file
  (interface "StringCat"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "StringCat" (exports "StringCat")
    (reveal "(ident "T")" (process
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (print (add (string-lit "received: ") (string-lit "value"))) (send (ident "R") (ident "x")))))))))))
