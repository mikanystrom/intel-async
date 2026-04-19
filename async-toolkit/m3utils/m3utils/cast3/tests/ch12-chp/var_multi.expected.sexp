(cast3-file
  (interface "VarMulti"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "VarMulti" (exports "VarMulti")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
