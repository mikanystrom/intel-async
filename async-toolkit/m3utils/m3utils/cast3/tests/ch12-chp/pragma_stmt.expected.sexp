(cast3-file
  (interface "PragmaStmt"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PragmaStmt" (exports "PragmaStmt")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (pragma "max_cycles" ((int-lit 3))) (send (ident "R") (ident "x"))))))))))
