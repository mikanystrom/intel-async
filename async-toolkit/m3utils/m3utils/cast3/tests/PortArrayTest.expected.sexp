(cast3-file
  (interface "PortArrayTest"
    (type-opaque "T" (process-type
        (port "L" - (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8))))
        (port "R" + (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8)))))))
  (module "PortArrayTest" (exports "PortArrayTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (array-access (ident "L") (int-lit 0)) (ident "x")) (send (array-access (ident "R") (int-lit 0)) (ident "x")) (recv (array-access (ident "L") (int-lit 1)) (ident "x")) (send (array-access (ident "R") (int-lit 1)) (ident "x")) (recv (array-access (ident "L") (int-lit 2)) (ident "x")) (send (array-access (ident "R") (int-lit 2)) (ident "x")) (recv (array-access (ident "L") (int-lit 3)) (ident "x")) (send (array-access (ident "R") (int-lit 3)) (ident "x"))))))))))
