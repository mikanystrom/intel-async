(cast3-file
  (interface "PrintOverloads"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "PrintOverloads" (exports "PrintOverloads")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (print (string-lit "value: ")) (print (ident "x")) (print (gt (ident "x") (int-lit 0))))))))))))
