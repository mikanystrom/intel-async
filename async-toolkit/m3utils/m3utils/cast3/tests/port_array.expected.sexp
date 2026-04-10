(cast3-file
  (interface "PortArrayTest"
    (type-opaque "T" (process-type
        (port-array "L" (range (int-lit 0) (int-lit 3)) - (bits-type (int-lit 8)))
        (port-array "R" (range (int-lit 0) (int-lit 3)) + (bits-type (int-lit 8))))))
  (module "PortArrayTest" (exports "PortArrayTest")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (recv (array-access (ident "L") (int-lit 0)) (ident "x")) (send (array-access (ident "R") (int-lit 0)) (ident "x")) (recv (array-access (ident "L") (int-lit 1)) (ident "x")) (send (array-access (ident "R") (int-lit 1)) (ident "x")) (recv (array-access (ident "L") (int-lit 2)) (ident "x")) (send (array-access (ident "R") (int-lit 2)) (ident "x")) (recv (array-access (ident "L") (int-lit 3)) (ident "x")) (send (array-access (ident "R") (int-lit 3)) (ident "x"))))))))
