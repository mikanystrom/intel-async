(cast3-file
  (interface "StringIntConcat"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "StringIntConcat" (exports "StringIntConcat")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (bits-type (int-lit 8))) (seq (assign (ident "n") (int-lit 42)) (print (add (string-lit "value=") (ident "n"))) (send (ident "R") (ident "n"))))))))))
