(cast3-file
  (interface "SimpleIf"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SimpleIf" (exports "SimpleIf")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (simple-if
                (guard (gt (ident "x") (int-lit 10))
                  (assign (ident "x") (int-lit 10)))
                (guard (eq (ident "x") (int-lit 0))
                  (assign (ident "x") (int-lit 1)))) (send (ident "R") (ident "x"))))))))))
