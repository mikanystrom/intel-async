(cast3-file
  (interface "PeekExpr"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PeekExpr" (exports "PeekExpr")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (loop
          (seq (assign (ident "x") (peek (ident "L"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
