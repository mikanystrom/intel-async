(cast3-file
  (interface "AssignCompoundShift"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCompoundShift" (exports "AssignCompoundShift")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "x") (lshift (ident "x") (int-lit 2))) (assign (ident "x") (rshift (ident "x") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
