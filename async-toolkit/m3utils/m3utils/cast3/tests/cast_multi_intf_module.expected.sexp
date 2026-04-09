(cast3-file
  (interface "Reader"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Writer"
    (type-opaque "T" (process-type
        (port "W" - (nat-sugar-type (int-lit 8))))))
  (module "RW" (exports "Reader" "Writer")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "W") (ident "x")) (send (ident "R") (ident "x"))))))))
