(cast3-file
  (interface "StringConv"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "StringConv" (exports "StringConv")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (print (add (string-lit "hex: ") (string-conv (ident "x") (int-lit 16)))) (print (add (string-lit "dec: ") (string-conv (ident "x") (int-lit 10)))))))))))))
