(cast3-file
  (interface "AssignCompoundSub"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCompoundSub" (exports "AssignCompoundSub")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "x") (sub (ident "x") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
