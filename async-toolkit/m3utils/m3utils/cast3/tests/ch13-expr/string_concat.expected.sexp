(cast3-file
  (interface "StringConcat"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "StringConcat" (exports "StringConcat")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (print (add (string-lit "value: ") (ident "x"))) (send (ident "R") (ident "x"))))))))))
