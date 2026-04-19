(cast3-file
  (interface "AssignCompoundMul"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCompoundMul" (exports "AssignCompoundMul")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "x") (mul (ident "x") (int-lit 2))) (send (ident "R") (ident "x"))))))))))
