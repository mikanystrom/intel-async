(cast3-file
  (interface "ParenStmt"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8)))
        (port "S" + (bits-type (int-lit 8))))))
  (module "ParenStmt" (exports "ParenStmt")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (par (seq (recv (ident "A") (ident "a")) (send (ident "R") (ident "a"))) (seq (recv (ident "B") (ident "b")) (send (ident "S") (ident "b")))))))))))
