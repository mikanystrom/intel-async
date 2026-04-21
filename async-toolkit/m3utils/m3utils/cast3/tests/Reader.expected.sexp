(cast3-file
  (interface "Reader"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Writer"
    (type-opaque "T" (process-type
        (port "W" - (nat-sugar-type (int-lit 8))))))
  (module "RW" (exports (ident "Reader") (ident "Writer"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "W") (ident "x")) (send (ident "R") (ident "x"))))))))))
