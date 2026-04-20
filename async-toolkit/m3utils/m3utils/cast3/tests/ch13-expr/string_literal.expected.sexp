(cast3-file
  (interface "StringLiteral"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "StringLiteral" (exports "StringLiteral")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (print (string-lit "hello
world")) (send (ident "R") (ident "x"))))))))))
