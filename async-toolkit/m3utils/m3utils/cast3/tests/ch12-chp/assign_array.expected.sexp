(cast3-file
  (interface "AssignArray"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignArray" (exports "AssignArray")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "mem" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8)))) (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (array-access (ident "mem") (int-lit 0)) (ident "x")) (send (ident "R") (array-access (ident "mem") (int-lit 0)))))))))))
