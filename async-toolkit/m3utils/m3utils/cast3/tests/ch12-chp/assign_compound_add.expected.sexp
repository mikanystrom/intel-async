(cast3-file
  (interface "AssignCompoundAdd"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCompoundAdd" (exports "AssignCompoundAdd")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "x") (add (ident "x") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
