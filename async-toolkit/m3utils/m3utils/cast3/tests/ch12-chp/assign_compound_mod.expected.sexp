(cast3-file
  (interface "AssignCompoundMod"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCompoundMod" (exports "AssignCompoundMod")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "x") (mod (ident "x") (int-lit 3))) (send (ident "R") (ident "x"))))))))))
